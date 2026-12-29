import Foundation
import Testing
@testable import SSQCore

@Suite("SSQQuant V2 GlobalOptimalSolver & ShadowSimulationArena Tests")
struct GlobalOptimalAndShadowArenaTests {
    private func makeRandomDraws(count: Int, seed: UInt64) -> [DrawRecord] {
        var rng = SeededRNG(seed: seed)
        var draws: [DrawRecord] = []
        draws.reserveCapacity(count)
        for t in 0..<count {
            var pool = Array(UInt8(1)...UInt8(33))
            for i in 0..<6 {
                let j = i + Int(rng.next() % UInt64(33 - i))
                pool.swapAt(i, j)
            }
            draws.append(DrawRecord(
                issue: String(format: "%07d", 2020001 + t),
                date: "2024-01-01",
                reds: Array(pool.prefix(6)).sorted(),
                blue: UInt8(1 + Int(rng.next() % 16)),
                poolAmount: 1_200_000_000
            ))
        }
        return draws
    }

    @Test("GlobalOptimalSolver is deterministic, excludes historical exact matches, and beats random checks")
    func exactGlobalOptimalityAndDeterminism() {
        let draws = makeRandomDraws(count: 200, seed: 20261228)
        let state = WalkForwardBacktest.buildLatestCausalState(from: draws)

        let res1 = GlobalOptimalSolver.solveExact(state: state, policy: .initial, poolYuan: 1_200_000_000, isSpecialProvisionActive: false)
        let res2 = GlobalOptimalSolver.solveExact(state: state, policy: .initial, poolYuan: 1_200_000_000, isSpecialProvisionActive: false)

        // 100% 确定性
        #expect(res1.ticket.reds == res2.ticket.reds)
        #expect(res1.ticket.blue == res2.ticket.blue)
        #expect(abs(res1.totalObjective - res2.totalObjective) < 1e-12)
        #expect(res1.ticket.style == .unifiedOptimal)
        #expect(res1.searchSpaceSize == 17_721_088)

        // 严格剔除历史原号
        let optMask = DrawRecord(issue: "x", date: "", reds: res1.ticket.reds, blue: res1.ticket.blue).redMask
        #expect(!state.histExactSet.contains(optMask))

        // 与 5,000 组随机采样候选精确对照，全局最优解绝不被反超
        let evLUT = EVScoreLUT(poolYuan: 1_200_000_000, isSpecialProvisionActive: false)
        let redDist = FactorEngine.computeRedDistribution(state: state, weights: PolicyVersion.initial.redWeights)
        let blueDist = FactorEngine.computeBlueDistribution(state: state, weights: PolicyVersion.initial.blueWeights)
        let rLogs = redDist.probs.map { log(max(1e-12, $0)) }
        let rMu = rLogs.reduce(0.0, +) / 33.0
        let rVar = rLogs.reduce(0.0) { $0 + ($1 - rMu) * ($1 - rMu) } / 33.0
        let rStd = max(1e-6, sqrt(6.0 * rVar * (27.0 / 32.0)))
        let bLogs = blueDist.probs.map { log(max(1e-12, $0)) }
        let bMu = bLogs.reduce(0.0, +) / 16.0
        let bStd = max(1e-6, sqrt(bLogs.reduce(0.0) { $0 + ($1 - bMu) * ($1 - bMu) } / 16.0))
        let prec = state.mahalanobis.precisionMatrix()
        let lut = MacroLUT.shared
        let w = res1.pillarWeightsUsed

        var rng = SeededRNG(seed: 777666)
        for _ in 0..<5000 {
            var bag = Array(UInt8(1)...UInt8(33))
            for i in 0..<6 {
                let j = i + Int(rng.next() % UInt64(33 - i))
                bag.swapAt(i, j)
            }
            let reds = Array(bag.prefix(6)).sorted()
            let blue = UInt8(1 + Int(rng.next() % 16))
            let mask = DrawRecord(issue: "r", date: "", reds: reds, blue: blue).redMask
            if state.histExactSet.contains(mask) { continue }

            let zRed = rVar < 1e-12 ? 0.0 : (reds.reduce(0.0) { $0 + rLogs[Int($1 - 1)] } - 6.0 * rMu) / rStd
            let zBlue = (bLogs[Int(blue - 1)] - bMu) / bStd
            let m = MacroStructure.extractMetrics(redsOneBased: reds, mask: mask, prevMask: state.prevRedMask)
            let aep = MacroStructure.structureScore(metrics: m, lut: lut)
            let zAEP = (aep - lut.structureScoreMean) / max(1e-4, lut.structureScoreStdDev)
            let dM2 = state.mahalanobis.squaredDistance(vector: m.featureVector(), precision: prec)
            let zMahal = EmpiricalMahalanobisModel.standardizedProximityZ(proximityScore: -0.5 * dM2)
            let zStruct = 0.65 * zAEP + 0.35 * zMahal
            let ac = AntiCrowdingEV.score(redsOneBased: reds, redMask: mask, blueOneBased: blue, prevMask: state.prevRedMask, histExactSet: state.histExactSet)
            let zEV = evLUT.zScore(antiCrowdingScore: ac)
            let obj = w.wProb * (zRed + zBlue) + w.wStruct * zStruct + w.wEV * zEV
            #expect(res1.totalObjective >= obj - 1e-7)
        }
    }

    @Test("Wasserstein-1, EmpiricalMahalanobisModel & James-Stein shrinkage accuracy")
    func mathematicalPrimitives() {
        #expect(abs(ShadowSimulationArena.wasserstein1Distance(picked: [1, 5, 10, 15, 20, 30], drawn: [1, 5, 10, 15, 20, 30])) < 1e-12)
        #expect(abs(ShadowSimulationArena.wasserstein1Distance(picked: [1, 5, 10, 15, 20, 30], drawn: [3, 7, 12, 17, 22, 32]) - 2.0) < 1e-12)

        var mahal = EmpiricalMahalanobisModel()
        let draws = makeRandomDraws(count: 150, seed: 4242)
        var prevMask: UInt64 = 0
        for d in draws {
            let m = MacroStructure.extractMetrics(redsOneBased: d.reds, mask: d.redMask, prevMask: prevMask)
            mahal.ingest(vector: m.featureVector())
            prevMask = d.redMask
        }
        let prec = mahal.precisionMatrix()
        #expect(abs(mahal.squaredDistance(vector: mahal.mean, precision: prec)) < 1e-10)
        #expect(mahal.squaredDistance(vector: mahal.mean.map { $0 + 5.0 }, precision: prec) > 0.0)

        let tinyNoise = (0..<33).map { i in (i % 2 == 0) ? 0.5 : -0.5 }
        let shrunk = FactorEngine.jamesSteinShrink(tinyNoise)
        #expect(shrunk.allSatisfy { abs($0) < 1e-12 })
    }

    @Test("ShadowSimulationArena causal warm-start, live idempotency & Monte Carlo calibration")
    func shadowArenaEndToEnd() {
        let draws = makeRandomDraws(count: 260, seed: 888999)
        let (arena, evolved) = ShadowSimulationArena.runHistoricalWarmStart(
            draws: draws,
            initialPolicy: .initial,
            shadowReplayWindow: 60
        )
        #expect(arena.isWarmStartCompleted)
        #expect(arena.warmStartDrawCount == 260)
        #expect(arena.shadowReplayDraws == 60)
        #expect(arena.armStats.count == 8)
        #expect(evolved.redWeights.count == 8)
        #expect(evolved.blueWeights.count == 6)
        #expect(evolved.redWeights[0] >= 0.249)
        #expect(evolved.blueWeights[0] >= 0.299)

        // 幂等性校验：同一期结算两次不重复累加
        let priorDraws = Array(draws.prefix(259))
        let targetDraw = draws[259]
        let stateBefore = WalkForwardBacktest.buildLatestCausalState(from: priorDraws)
        let opt = GlobalOptimalSolver.solveExact(state: stateBefore, policy: evolved)
        let shadows = GlobalOptimalSolver.solveAllShadowArms(state: stateBefore, policy: evolved)
        let seed = RecommendationSnapshot.makeSeed(forIssue: targetDraw.issue)
        var tix: [SnapshotTicket] = [
            SnapshotTicket(group: .optimal, style: .unifiedOptimal, shadowArm: opt.activeArm, rank: 1, reds: opt.ticket.reds, blue: opt.ticket.blue, antiCrowdingScore: opt.ticket.antiCrowdingScore, structureScore: opt.ticket.structureScore, modeledPostTaxEV: opt.afterTaxEV)
        ]
        for (idx, arm) in ShadowArmID.allCases.enumerated() {
            if let st = shadows[arm] {
                tix.append(SnapshotTicket(group: .shadowChallenger, style: .unifiedOptimal, shadowArm: arm, rank: idx + 1, reds: st.reds, blue: st.blue, antiCrowdingScore: st.antiCrowdingScore, structureScore: st.structureScore, modeledPostTaxEV: 1.0))
            }
        }
        tix.append(contentsOf: RecommendationSnapshot.generateControlTickets(seed: seed, count: 32, prevMask: stateBefore.prevRedMask, histExactSet: stateBefore.histExactSet, poolYuan: 1_200_000_000, isSpecialProvisionActive: false))
        let snap = RecommendationSnapshot(
            targetIssue: targetDraw.issue,
            policyVersionTag: evolved.versionTag,
            tunerVersionTag: "t1.0",
            isSpecialProvisionActive: false,
            redProbs: [Double](repeating: 1.0 / 33.0, count: 33),
            blueProbs: [Double](repeating: 1.0 / 16.0, count: 16),
            styleWeightsAtCapture: AutoTunerState.uniformWeightsMap,
            tickets: tix,
            randomSeed: seed
        )

        let step1 = ShadowSimulationArena.stepLiveDraw(arena: arena, policy: evolved, snapshot: snap, draw: targetDraw, causalStateBeforeDraw: stateBefore)
        #expect(step1.newArena.liveSettledDraws == 1)
        #expect(step1.postMortem != nil)
        let step2 = ShadowSimulationArena.stepLiveDraw(arena: step1.newArena, policy: step1.newPolicy, snapshot: snap, draw: targetDraw, causalStateBeforeDraw: stateBefore)
        #expect(step2.newArena.liveSettledDraws == 1)
        #expect(step2.postMortem == nil)

        // 蒙特卡洛零假设误晋升率严格 <= 5%
        let mc = ShadowSimulationArena.runMonteCarloCalibration(trajectories: 100, drawsPerTrajectory: 100)
        #expect(mc.nullFalsePromotionRate <= 0.05)
    }

    @Test("Legacy 6-red/5-blue PolicyVersion & v1/v2 VaultSnapshot migrate seamlessly")
    func legacyMigrationCompatibility() throws {
        let oldPolicyJSON = """
        {
          "id": "22222222-3333-4444-5555-666666666666",
          "versionTag": "v1.3",
          "createdAt": "2026-12-10T00:00:00Z",
          "redWeights": [0.30, 0.14, 0.14, 0.14, 0.14, 0.14],
          "blueWeights": [0.36, 0.16, 0.16, 0.16, 0.16],
          "antiCrowdingFloor": 0.80,
          "oosMetrics": {
            "evaluatedDraws": 0, "redSetCrossEntropy": 3.49, "redBrier": 0.148,
            "blueLogLoss": 2.77, "blueBrier": 0.9375, "llssRedBps": 0, "llssBlueBps": 0,
            "bssRed": 0, "bssBlue": 0, "top10RedHitAvg": 1.81, "blueECE": 0,
            "sumBias": 0, "sumRMSE": 21.42, "dmRedT": 0, "dmBlueT": 0
          },
          "consecutiveDegradedMonths": 0,
          "note": "legacy"
        }
        """
        let migrated = try VaultSnapshot.makeDecoder().decode(PolicyVersion.self, from: Data(oldPolicyJSON.utf8))
        #expect(migrated.redWeights.count == 8)
        #expect(migrated.blueWeights.count == 6)
        #expect(abs(migrated.redWeights.reduce(0.0, +) - 1.0) < 1e-9)
        #expect(abs(migrated.blueWeights.reduce(0.0, +) - 1.0) < 1e-9)
        #expect(migrated.activeShadowArm == .triPillarBalanced)
    }
}
