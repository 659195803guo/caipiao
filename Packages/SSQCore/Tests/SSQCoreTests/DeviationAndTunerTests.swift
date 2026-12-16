import Foundation
import Testing
@testable import SSQCore

@Suite("Deviation Analysis, Sequential Evidence & AutoTuner Tests")
struct DeviationAndTunerTests {
    @Test("Hypergeometric PMF moments, Wilson/Clopper-Pearson & Kish DEFF/ESS")
    func baselineMathAndDEFF() {
        let pmfs = (0...6).map { SpecialFunctions.hypergeometricPMF(k: $0) }
        let sumP = pmfs.reduce(0.0, +)
        let meanP = (0...6).reduce(0.0) { $0 + Double($1) * pmfs[$1] }
        let varP = (0...6).reduce(0.0) { $0 + pow(Double($1) - meanP, 2.0) * pmfs[$1] }
        #expect(abs(sumP - 1.0) < 1e-10)
        #expect(abs(meanP - (12.0 / 11.0)) < 1e-10)
        #expect(abs(varP - (729.0 / 968.0)) < 1e-10)

        let w = SpecialFunctions.wilsonInterval(successes: 10, trials: 150)
        #expect(abs(w.lower - 0.0366) < 0.002)
        #expect(abs(w.upper - 0.1184) < 0.002)

        let cp = SpecialFunctions.clopperPearsonInterval(successes: 0, trials: 150)
        #expect(cp.lower == 0.0)
        #expect(abs(cp.upper - 0.0243) < 0.002)

        let identical = (1...5).map { idx in
            SnapshotTicket(
                group: .style,
                style: .compositeOptimal,
                rank: idx,
                reds: [1, 2, 3, 4, 5, 6],
                blue: 7,
                antiCrowdingScore: 50,
                structureScore: 0,
                modeledPostTaxEV: 1.0
            )
        }
        let deff = RecommendationSnapshot.computeDEFF(tickets: identical, isSpecialProvisionActive: false)
        #expect(abs(deff.deffRed - 5.0) < 1e-6)
        #expect(abs(deff.essRed - 1.0) < 1e-6)
    }

    @Test("Conditional Bernoulli DP SLL matches uniform ln C(33,6)")
    func conditionalBernoulliDP() {
        let uniformProbs = [Double](repeating: 1.0 / 33.0, count: 33)
        let drawn: Set<Int> = [0, 5, 11, 18, 25, 32]
        let (sll, pits) = DeviationEngine.conditionalBernoulliDP(
            redProbs: uniformProbs,
            drawnZeroBased: drawn,
            issue: "2026144"
        )
        #expect(abs(sll - SpecialFunctions.logComb(n: 33, k: 6)) < 1e-6)
        #expect(pits.count == 33)
        #expect(pits.allSatisfy { $0 >= 0.0 && $0 <= 1.0 })
    }

    @Test("Betting e-process, PrPl-EB CS & e-BH thresholds")
    func sequentialEvidenceAndEBH() {
        let (rej, kStar) = SequentialEvidence.eBH(eValues: [82.0, 41.0, 10.0, 2.0], alpha: 0.05)
        #expect(kStar == 2)
        #expect(rej == [true, true, false, false])

        var ep = EProcessState(m0: 0.5, priorVar: 0.004, method: .agrapa, direction: 1.0)
        var cs = PrPlEBState(alpha: 0.05, c: 0.5)
        for _ in 0..<80 {
            _ = ep.update(x: 0.56)
            _ = cs.update(y: 0.56)
        }
        #expect(ep.eValue > 20.0)
        #expect(cs.lower <= 0.56 && cs.upper >= 0.56)
    }

    @Test("Pure-null simulation keeps false weighting <= 5% and signal/degradation respond")
    func autoTunerNullSignalAndRollback() {
        var falseWeighted = 0
        for seedIdx in 1...80 {
            var rng = SeededRNG(seed: UInt64(seedIdx * 7919))
            var snaps: [RecommendationSnapshot] = []
            var draws: [DrawRecord] = []
            for t in 1...200 {
                let iss = String(2025000 + t)
                snaps.append(makeSnap(issue: iss, rng: &rng))
                draws.append(randomDraw(issue: iss, rng: &rng))
            }
            let (st, actions) = AutoTuner.step(state: .initial, snapshots: snaps, draws: draws)
            if actions.contains(where: { $0.kind == .autoTune }) || st.regimeState == .activeWeighted {
                falseWeighted += 1
            }
        }
        #expect(Double(falseWeighted) / 80.0 <= 0.05)

        var sigRng = SeededRNG(seed: 99991)
        var sigSnaps: [RecommendationSnapshot] = []
        var sigDraws: [DrawRecord] = []
        for t in 1...180 {
            let iss = String(2025000 + t)
            let d = randomDraw(issue: iss, rng: &sigRng)
            sigDraws.append(d)
            sigSnaps.append(makeSnap(issue: iss, rng: &sigRng, boostStyle: .compositeOptimal, liftProb: 0.35, targetDraw: d))
        }
        let (sigState, sigActions) = AutoTuner.step(state: .initial, snapshots: sigSnaps, draws: sigDraws)
        #expect(sigState.regimeState == .activeWeighted)
        #expect(sigActions.contains(where: { $0.kind == .autoTune }))

        var badRng = SeededRNG(seed: 55555)
        var badSnaps: [RecommendationSnapshot] = []
        var badDraws: [DrawRecord] = []
        for t in 1...80 {
            let iss = String(2025000 + t)
            let d = randomDraw(issue: iss, rng: &badRng)
            badDraws.append(d)
            badSnaps.append(makeSnap(issue: iss, rng: &badRng, degradeStyle: .classicCold, targetDraw: d))
        }
        let (badState, badActions) = AutoTuner.step(state: .initial, snapshots: badSnaps, draws: badDraws)
        #expect(badActions.contains(where: { $0.kind == .autoRollback }))
        #expect(badState.temperatureScale > 1.0)
    }

    @Test("Snapshot freeze immutability, deterministic control & Vault v1->v2 merge")
    func snapshotFreezeAndVaultMerge() throws {
        let seedA = RecommendationSnapshot.makeSeed(forIssue: "2026144")
        let c1 = RecommendationSnapshot.generateControlTickets(
            seed: seedA,
            count: 20,
            prevMask: 0,
            histExactSet: [],
            poolYuan: 1_200_000_000,
            isSpecialProvisionActive: false
        )
        var frozen = RecommendationSnapshot(
            targetIssue: "2026144",
            policyVersionTag: "v1.0",
            tunerVersionTag: "t1.0",
            isSpecialProvisionActive: false,
            redProbs: [Double](repeating: 1.0 / 33.0, count: 33),
            blueProbs: [Double](repeating: 1.0 / 16.0, count: 16),
            styleWeightsAtCapture: AutoTunerState.uniformWeightsMap,
            tickets: c1,
            randomSeed: seedA
        )
        frozen.freeze()
        #expect(frozen.isFrozen && frozen.verifyDigest())

        let v1JSON = """
        {
          "schemaVersion": 1,
          "updatedAt": "2026-12-15T00:00:00Z",
          "deviceName": "OldPhone",
          "tickets": [],
          "policies": [],
          "budgetConfig": {"monthlyLimitYuan": 200},
          "journal": []
        }
        """
        let v1 = try VaultSnapshot.makeDecoder().decode(VaultSnapshot.self, from: Data(v1JSON.utf8))
        #expect(v1.snapshots.isEmpty)

        let unfrozen = RecommendationSnapshot(
            targetIssue: "2026144",
            capturedAt: Date().addingTimeInterval(3600),
            policyVersionTag: "v1.0",
            tunerVersionTag: "t1.0",
            isSpecialProvisionActive: false,
            redProbs: [Double](repeating: 1.0 / 33.0, count: 33),
            blueProbs: [Double](repeating: 1.0 / 16.0, count: 16),
            styleWeightsAtCapture: AutoTunerState.uniformWeightsMap,
            tickets: c1,
            isFrozen: false,
            randomSeed: seedA
        )
        let merged = VaultMerger.merge(
            local: VaultSnapshot(snapshots: [unfrozen]),
            remote: VaultSnapshot(snapshots: [frozen])
        )
        #expect(merged.snapshots.first?.isFrozen == true)
    }

    @Test("TicketOCRParser extracts issue, multiplier and multi-format tickets")
    func ocrParser() {
        let lines = [
            "中国福利彩票 双色球",
            "第2026144期 2026-12-15",
            "① 04 11 16 24 29 33 + 07 (2倍)",
            "② 02 09 14 21 28 32 : 12",
            "3. 01 05 13 19 25 31 - 03",
            "站号: 31010023 金额: 12元"
        ]
        let parsed = TicketOCRParser.parse(lines: lines)
        #expect(parsed.targetIssue == "2026144")
        #expect(parsed.multiplier == 2)
        #expect(parsed.entries.count == 3)
        #expect(parsed.entries[0].reds == [4, 11, 16, 24, 29, 33] && parsed.entries[0].blue == 7)
    }

    private func randomDraw(issue: String, rng: inout SeededRNG) -> DrawRecord {
        var bag = Array(UInt8(1)...UInt8(33))
        for i in 0..<6 {
            let j = i + Int(rng.next() % UInt64(33 - i))
            bag.swapAt(i, j)
        }
        return DrawRecord(issue: issue, date: "2026-01-01", reds: Array(bag.prefix(6)).sorted(), blue: UInt8((rng.next() % 16) + 1), poolAmount: 1_000_000_000)
    }

    private func makeSnap(
        issue: String,
        rng: inout SeededRNG,
        boostStyle: RecommendationStyle? = nil,
        liftProb: Double = 0.0,
        degradeStyle: RecommendationStyle? = nil,
        targetDraw: DrawRecord? = nil
    ) -> RecommendationSnapshot {
        var tickets: [SnapshotTicket] = []
        func randTicket(group: SnapshotGroup, style: RecommendationStyle?, rank: Int) -> SnapshotTicket {
            if let st = style, st == boostStyle, let d = targetDraw, rng.nextUniform() < liftProb {
                var reds = Array(d.reds.prefix(3))
                var pool = Array(UInt8(1)...UInt8(33)).filter { !d.reds.contains($0) }
                for i in 0..<3 {
                    let j = i + Int(rng.next() % UInt64(pool.count - i))
                    pool.swapAt(i, j)
                    reds.append(pool[i])
                }
                return SnapshotTicket(group: group, style: style, rank: rank, reds: reds.sorted(), blue: d.blue, antiCrowdingScore: 70, structureScore: 0, modeledPostTaxEV: 1.0)
            }
            if let st = style, st == degradeStyle, let d = targetDraw {
                var pool = Array(UInt8(1)...UInt8(33)).filter { !d.reds.contains($0) }
                for i in 0..<6 {
                    let j = i + Int(rng.next() % UInt64(pool.count - i))
                    pool.swapAt(i, j)
                }
                return SnapshotTicket(group: group, style: style, rank: rank, reds: Array(pool.prefix(6)).sorted(), blue: UInt8((Int(d.blue) % 16) + 1), antiCrowdingScore: 50, structureScore: 0, modeledPostTaxEV: 1.0)
            }
            var bag = Array(UInt8(1)...UInt8(33))
            for i in 0..<6 {
                let j = i + Int(rng.next() % UInt64(33 - i))
                bag.swapAt(i, j)
            }
            return SnapshotTicket(group: group, style: style, rank: rank, reds: Array(bag.prefix(6)).sorted(), blue: UInt8((rng.next() % 16) + 1), antiCrowdingScore: 60, structureScore: 0, modeledPostTaxEV: 1.0)
        }

        for style in RecommendationStyle.allCases {
            for r in 1...5 { tickets.append(randTicket(group: .style, style: style, rank: r)) }
        }
        for r in 1...20 { tickets.append(randTicket(group: .randomControl, style: nil, rank: r)) }
        return RecommendationSnapshot(
            targetIssue: issue,
            policyVersionTag: "v1.0",
            tunerVersionTag: "t1.0",
            isSpecialProvisionActive: false,
            redProbs: [Double](repeating: 1.0 / 33.0, count: 33),
            blueProbs: [Double](repeating: 1.0 / 16.0, count: 16),
            styleWeightsAtCapture: AutoTunerState.uniformWeightsMap,
            tickets: tickets,
            randomSeed: RecommendationSnapshot.makeSeed(forIssue: issue)
        )
    }
}
