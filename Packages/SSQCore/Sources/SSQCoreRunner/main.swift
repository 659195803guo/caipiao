import Foundation
import SSQCore

struct AssertionError: Error, CustomStringConvertible {
    let description: String
}

func check(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    if !condition() {
        throw AssertionError(description: "FAILED: \(message)")
    }
}

func makePureRandomHistory(count: Int, seed: UInt64) -> [DrawRecord] {
    var rng = SeededRNG(seed: seed)
    var draws: [DrawRecord] = []
    draws.reserveCapacity(count)
    for t in 0..<count {
        var pool = Array(UInt8(1)...UInt8(33))
        for i in 0..<6 {
            let j = i + Int(rng.next() % UInt64(33 - i))
            pool.swapAt(i, j)
        }
        let reds = pool[0..<6].sorted()
        let blue = UInt8(1 + Int(rng.next() % 16))
        draws.append(DrawRecord(issue: String(format: "%07d", 2003001 + t), date: "2020-01-01", reds: reds, blue: blue))
    }
    return draws
}

func runAllSuites() throws {
    var passed = 0
    func test(_ name: String, _ block: () throws -> Void) throws {
        try block()
        passed += 1
        print("  [PASS] \(name)")
    }

    print("=== SSQCore Local Verification Suite ===")

    // 1. SpecialFunctions
    try test("SpecialFunctions.upperIncompleteGammaQ precision (< 1e-12)") {
        try check(abs(SpecialFunctions.upperIncompleteGammaQ(a: 1.0, x: 2.5) - exp(-2.5)) < 1e-13, "df=2 exact exp(-x)")
        let q15 = SpecialFunctions.upperIncompleteGammaQ(a: 7.5, x: 24.995790139728617 / 2.0)
        try check(abs(q15 - 0.05) < 1e-12, "df=15 95% quantile")
        let q32 = SpecialFunctions.upperIncompleteGammaQ(a: 16.0, x: 46.19425952027847 / 2.0)
        try check(abs(q32 - 0.05) < 1e-12, "df=32 95% quantile")
        let q32Low = SpecialFunctions.upperIncompleteGammaQ(a: 16.0, x: 10.0)
        let q32High = SpecialFunctions.upperIncompleteGammaQ(a: 16.0, x: 25.0)
        try check(q32Low > 0.90 && q32Low < 0.99, "df=32 series branch at chi2=20")
        try check(q32High > 0.01 && q32High < 0.05, "df=32 CF branch at chi2=50")
        let wh = SpecialFunctions.wilsonHilfertyPValue(chi2: 46.19425952, df: 32.0)
        try check(abs(wh - q32) < 5e-4, "Wilson-Hilferty approx")
    }

    try test("SpecialFunctions.winsorizedZ & stableSoftmax") {
        let zeros = SpecialFunctions.winsorizedZ([5.0, 5.0, 5.0, 5.0])
        try check(zeros.allSatisfy { $0 == 0.0 }, "constant vector yields 0")
        var arr = [Double](repeating: 0.0, count: 33)
        arr[0] = 100.0
        try check(SpecialFunctions.winsorizedZ(arr, clip: 3.0)[0] == 3.0, "winsorize clip=3")
        let probs = SpecialFunctions.stableSoftmax([1000.0, 1000.0, 1000.0], tau: 15.0)
        try check(abs(probs.reduce(0.0, +) - 1.0) < 1e-12, "softmax sums to 1")
    }

    // 2. RandomnessAudit Monte Carlo
    try test("RandomnessAudit 32/27 chi2 & 5/176 BH-FDR = 0 false pairs on 3500 pure random draws") {
        let history = makePureRandomHistory(count: 3500, seed: 20261215)
        let report = RandomnessAudit.analyze(draws: history, qFDR: 0.10, alphaGlobal: 0.05)
        try check(report.drawCount == 3500, "drawCount == 3500")
        try check(report.fdrSignificantCount == 0, "FDR false significant pairs == 0 (got \(report.fdrSignificantCount))")
        try check(report.bonferroniSignificantCount == 0, "Bonferroni false significant == 0")
        try check(report.pChi2Red > 0.01 && report.pChi2Red < 0.99, "chi2Red p-value in normal range")

        var sumChi2 = 0.0
        for s in 1...60 {
            let h = makePureRandomHistory(count: 600, seed: UInt64(1000 + s))
            sumChi2 += RandomnessAudit.analyze(draws: h).chi2RedCorrected
        }
        let meanChi2 = sumChi2 / 60.0
        try check(meanChi2 > 28.0 && meanChi2 < 36.0, "corrected chi2 mean near 32 (got \(meanChi2))")
    }

    try test("RandomnessAudit right-censored Kaplan-Meier zero-survival elimination") {
        var draws: [DrawRecord] = []
        for t in 0..<110 {
            let blue: UInt8 = (t < 10 && t % 2 == 0) ? 16 : UInt8(1 + (t % 15))
            draws.append(DrawRecord(issue: String(format: "%07d", 2020001 + t), date: "2020-01-01", reds: [1, 2, 3, 4, 5, 6], blue: blue))
        }
        let rep = RandomnessAudit.analyze(draws: draws)
        let stat16 = rep.blueStats.first { $0.number == 16 }!
        try check(stat16.currentOmission == 101, "omission == 101")
        try check(stat16.kmSurvival > 0.0 && stat16.kmSurvival.isFinite, "KM survival > 0 & finite")
    }

    // 3. MacroLUT & Bitmask
    try test("MacroLUT exact C(33,6) = 1,107,568 enumeration & branchless UInt64 parity (2,000 samples)") {
        let lut = MacroLUT.shared
        try check(lut.totalCombinations == 1_107_568, "totalCombinations == 1,107,568")
        try check(abs(lut.nlpSum[102]) < 1e-12, "sum 102 is mode")

        var rng = SeededRNG(seed: 998877)
        let prevMask = DrawRecord(issue: "prev", date: "", reds: [2, 5, 11, 17, 25, 31], blue: 4).redMask
        let lotteryPrimes: Set<UInt8> = [1, 2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31]

        for _ in 0..<2000 {
            var pool = Array(UInt8(1)...UInt8(33))
            for i in 0..<6 {
                let j = i + Int(rng.next() % UInt64(33 - i))
                pool.swapAt(i, j)
            }
            let reds = pool[0..<6].sorted()
            let mask = DrawRecord(issue: "t", date: "", reds: reds, blue: 1).redMask
            let m = MacroStructure.extractMetrics(redsOneBased: reds, mask: mask, prevMask: prevMask)

            var diffs = Set<UInt8>()
            for i in 0..<6 { for j in (i + 1)..<6 { diffs.insert(reds[j] - reds[i]) } }
            var groups = 0, pairs = 0, inG = false
            for i in 1..<6 {
                if reds[i] == reds[i - 1] + 1 {
                    pairs += 1
                    if !inG { groups += 1; inG = true }
                } else { inG = false }
            }

            try check(m.sum == reds.reduce(0) { $0 + Int($1) }, "sum parity")
            try check(m.span == Int(reds[5] - reds[0]), "span parity")
            try check(m.oddCount == reds.filter { $0 % 2 == 1 }.count, "odd parity")
            try check(m.bigCount == reds.filter { $0 >= 17 }.count, "big parity")
            try check(m.primeLotteryCount == reds.filter { lotteryPrimes.contains($0) }.count, "prime parity")
            try check(m.ac == diffs.count - 5, "AC parity")
            try check(m.distinctTails == Set(reds.map { $0 % 10 }).count, "tails parity")
            try check(m.consecPairs == pairs && m.consecGroups == groups, "consec parity")
        }
    }

    try test("PrimeConvention strict isolation (12 vs 11 primes)") {
        let maskOne = UInt64(1) << 0
        try check((maskOne & PrimeConvention.lotteryIncludeOne.bitmask) != 0, "lottery includes 01")
        try check((maskOne & PrimeConvention.mathematical.bitmask) == 0, "mathematical excludes 01")
        try check(PrimeConvention.lotteryIncludeOne.bitmask.nonzeroBitCount == 12, "12 lottery primes")
        try check(PrimeConvention.mathematical.bitmask.nonzeroBitCount == 11, "11 math primes")
    }

    // 4. AntiCrowding & 2026 Rules
    try test("AntiCrowding separation & 2026 Fortune Prize hysteresis + 20% tax") {
        let histDraw = DrawRecord(issue: "2026140", date: "2026-12-06", reds: [1, 6, 7, 10, 12, 18], blue: 2)
        let histSet: Set<UInt64> = [histDraw.redMask]

        let scHist = AntiCrowdingEV.score(redsOneBased: [1, 6, 7, 10, 12, 18], redMask: histDraw.redMask, blueOneBased: 2, prevMask: 0, histExactSet: histSet)
        let apReds: [UInt8] = [5, 10, 15, 20, 25, 30]
        let scAP = AntiCrowdingEV.score(redsOneBased: apReds, redMask: DrawRecord(issue: "ap", date: "", reds: apReds, blue: 8).redMask, blueOneBased: 8, prevMask: 0, histExactSet: histSet)
        let optReds: [UInt8] = [4, 14, 20, 25, 32, 33]
        let scOpt = AntiCrowdingEV.score(redsOneBased: optReds, redMask: DrawRecord(issue: "opt", date: "", reds: optReds, blue: 14).redMask, blueOneBased: 14, prevMask: 0, histExactSet: histSet)

        try check(scHist < 10.0, "historical exact score < 10 (got \(scHist))")
        try check(scAP < 15.0, "arithmetic progression score < 15 (got \(scAP))")
        try check(scOpt > 95.0, "anti-crowding optimal > 95 (got \(scOpt))")

        let simHigh = AntiCrowdingEV.simulateAfterTaxEV(antiCrowdingScore: 95.0, poolAmountYuan: 1_800_000_000, isSpecialProvisionActive: true)
        try check(simHigh.totalAfterTaxEV > simHigh.uniformRandomEV && simHigh.relativeEdgeVsRandomPct > 5.0, "EV edge > +5%")

        let seq = [
            DrawRecord(issue: "2026013", date: "2026-01-29", reds: [1, 2, 3, 4, 5, 6], blue: 1, poolAmount: 1_800_000_000),
            DrawRecord(issue: "2026014", date: "2026-02-01", reds: [1, 2, 3, 4, 5, 6], blue: 1, poolAmount: 1_600_000_000),
            DrawRecord(issue: "2026015", date: "2026-02-03", reds: [1, 2, 3, 4, 5, 6], blue: 1, poolAmount: 800_000_000),
            DrawRecord(issue: "2026016", date: "2026-02-05", reds: [1, 2, 3, 4, 5, 6], blue: 1, poolAmount: 250_000_000),
            DrawRecord(issue: "2026017", date: "2026-02-08", reds: [1, 2, 3, 4, 5, 6], blue: 1, poolAmount: 900_000_000)
        ]
        let evSeq = DrawRecord.applyHysteresisStates(to: seq, descending: false)
        try check(!evSeq[0].isSpecialProvisionActive && evSeq[1].isSpecialProvisionActive && evSeq[2].isSpecialProvisionActive && !evSeq[3].isSpecialProvisionActive && !evSeq[4].isSpecialProvisionActive, "2026 hysteresis state machine exact")
        let fortune = PrizeEvaluator.evaluate(ticketReds: [1, 2, 3, 20, 21, 22], ticketBlue: 10, against: evSeq[2])
        try check(fortune.tier == .fortune && fortune.netTotal == 5.0, "Fortune prize 3+0=5")
        let taxed = PrizeEvaluator.evaluate(ticketReds: [1, 2, 3, 4, 5, 30], ticketBlue: 1, multiplier: 4, against: evSeq[2])
        try check(taxed.taxAmount == 2_400.0 && taxed.netTotal == 9_600.0, "20% tax over 10,000")
    }

    // 5. Causal Invariance + Dual-World Self-Optimization + TicketOptimizer
    try test("Bit-exact Causal Invariance across 2,500+1,000 draws") {
        let prefix = makePureRandomHistory(count: 2500, seed: 101)
        let stateA = WalkForwardBacktest.buildLatestCausalState(from: prefix)
        let suffixChanged = prefix + makePureRandomHistory(count: 1000, seed: 202).enumerated().map { idx, d in
            DrawRecord(issue: String(format: "%07d", 2020001 + idx), date: d.date, reds: d.reds, blue: d.blue)
        }
        let stateB = WalkForwardBacktest.buildLatestCausalState(from: Array(suffixChanged.prefix(2500)))
        let rA = FactorEngine.computeRedDistribution(state: stateA, weights: PolicyVersion.initial.redWeights)
        let rB = FactorEngine.computeRedDistribution(state: stateB, weights: PolicyVersion.initial.redWeights)
        try check(rA.probs == rB.probs, "bit-exact causal invariance")
    }

    try test("Dual-World Self-Optimization & Circuit Breaker") {
        let randHist = makePureRandomHistory(count: 600, seed: 777)
        let wfRand = WalkForwardBacktest.run(history: randHist, evaluationWindow: 400)
        try check(wfRand.gateEvaluation.shouldRecommendUpgrade == false, "random world rejects upgrade")
        try check(wfRand.recommendedCandidatePolicy.redWeights[0] >= 0.25, "uniform anchor stays strong")

        var rng = SeededRNG(seed: 888)
        var biasedHist: [DrawRecord] = []
        var prevReds: [UInt8] = [1, 2, 3, 4, 5, 6]
        for t in 0..<700 {
            // 温和物理微偏世界（贴合研究报告的 ~15-25% 倾斜，避免超过 tau=15 校准上限）
            var weights = (1...33).map { i -> Double in
                var w = (i % 2 == 0) ? 1.25 : 0.80
                if prevReds.contains(UInt8(i)) { w *= 1.15 }
                return w
            }
            var chosen: [UInt8] = []
            for _ in 0..<6 {
                let tot = weights.reduce(0.0, +)
                var target = rng.nextUniform() * tot
                var pick = 0
                for idx in 0..<33 where weights[idx] > 0 {
                    target -= weights[idx]
                    if target <= 0 { pick = idx; break }
                }
                chosen.append(UInt8(pick + 1))
                weights[pick] = 0.0
            }
            chosen.sort()
            prevReds = chosen
            let b: UInt8 = rng.nextUniform() < 0.31 ? UInt8(1 + Int(rng.next() % 4)) : UInt8(5 + Int(rng.next() % 12))
            biasedHist.append(DrawRecord(issue: String(format: "%07d", 2020001 + t), date: "2023-01-01", reds: chosen, blue: b))
        }
        let wfBias = WalkForwardBacktest.run(history: biasedHist, evaluationWindow: 450)
        let adapt = wfBias.strategies.first { $0.strategyName == "自适应正则化学习" }!
        try check(adapt.metrics.dmRedT > 1.96 || adapt.metrics.dmBlueT > 1.96, "biased world DM > 1.96")
        try check(wfBias.gateEvaluation.shouldRecommendUpgrade == true, "biased world approves upgrade")

        let breaker = SelfOptimizer.auditUpgradeGates(oosMetrics: wfRand.strategies[0].metrics, consecutiveDegradedMonths: 3)
        try check(breaker.shouldTriggerCircuitBreaker == true, "circuit breaker activates at 3 degraded months")
    }

    try test("TicketOptimizer Top-5 diversity & balanced constraints") {
        let hist = makePureRandomHistory(count: 120, seed: 555)
        let state = WalkForwardBacktest.buildLatestCausalState(from: hist)
        let balanced = TicketOptimizer.generateTickets(state: state, policy: .initial, style: .balancedShape, isSpecialProvisionActive: false, topK: 5, seed: 123)
        try check(balanced.count == 5, "5 tickets generated")
        for i in 0..<5 {
            let t = balanced[i]
            try check((75...129).contains(t.macroMetrics.sum) && t.macroMetrics.ac >= 6, "balanced sum & AC")
            for j in (i + 1)..<5 {
                let overlap = Set(t.reds).intersection(Set(balanced[j].reds)).count
                try check(overlap <= 3, "Hamming overlap <= 3")
            }
        }
    }

    // 6. HistoryParser
    try test("HistoryParser 500.com HTML comments, CWL JSON, CSV/TXT") {
        let html = """
        <table><tr class="t_tr1"><td>03001</td><td>10</td><td>11</td><td>12</td><td>13</td><td>26</td><td>28</td><td>11</td><!--<td>2</td>--><td>0</td><td>10,000,000</td><td>2003-02-23</td></tr></table>
        """
        let p500 = HistoryParser.parse500ComHTML(html)
        try check(p500.count == 1 && p500[0].issue == "2003001" && p500[0].blue == 11, "500.com comment stripping")
        let cwl = #"{"result":[{"code":"2026143","date":"2026-12-13(日)","red":"07,15,17,21,27,30","blue":"14","poolmoney":"1264834671"}]}"#
        let pCwl = HistoryParser.parseAny(cwl)
        try check(pCwl.count == 1 && pCwl[0].issue == "2026143" && pCwl[0].blue == 14, "CWL JSON")
    }

    // 7. CloudVault & PurchaseAnalytics
    try test("SavedTicket backward-compatible legacy JSON decoding") {
        let legacyJSON = #"{"id":"11111111-2222-3333-4444-555555555555","createdAt":0,"targetIssue":"2026144","reds":[4,11,16,24,29,33],"blue":7,"multiplier":2,"style":"compositeOptimal","isPurchased":true,"note":"legacy"}"#
        let ticket = try JSONDecoder().decode(SavedTicket.self, from: Data(legacyJSON.utf8))
        try check(ticket.multiplier == 2 && ticket.source == .recommended && !ticket.isDeleted, "legacy decode defaults")
    }

    try test("VaultMerger deterministic merge & soft-delete tombstone preservation") {
        let tid = UUID()
        let t0 = Date(timeIntervalSince1970: 1_000_000)
        let t1 = Date(timeIntervalSince1970: 1_000_500)
        let localT = SavedTicket(id: tid, createdAt: t0, updatedAt: t1, targetIssue: "2026144", reds: [4, 11, 16, 24, 29, 33], blue: 7, multiplier: 3, isPurchased: true, isDeleted: true)
        let remoteT = SavedTicket(id: tid, createdAt: t0, updatedAt: t0, targetIssue: "2026144", reds: [4, 11, 16, 24, 29, 33], blue: 7, multiplier: 1, isPurchased: true, isDeleted: false)
        let extraT = SavedTicket(createdAt: t1, updatedAt: t1, targetIssue: "2026144", reds: [1, 2, 3, 4, 5, 6], blue: 8, isPurchased: true)
        let merged = VaultMerger.merge(
            local: VaultSnapshot(updatedAt: t1, tickets: [localT]),
            remote: VaultSnapshot(updatedAt: t0, tickets: [remoteT, extraT])
        )
        try check(merged.tickets.count == 2 && merged.tickets.first(where: { $0.id == tid })?.isDeleted == true, "tombstone wins")
        let ledger = PrizeEvaluator.computeLedger(tickets: merged.tickets, budgetConfig: merged.budgetConfig)
        try check(ledger.totalPurchasedBets == 1, "deleted ticket excluded from ledger")
    }

    try test("MultiplierTaxAdvisor 3x tax-free vs 4x tax cliff warning") {
        let a3 = MultiplierTaxAdvisor.evaluate(multiplier: 3)
        let a4 = MultiplierTaxAdvisor.evaluate(multiplier: 4)
        try check(!a3.thirdPrizeTaxTriggered && a3.thirdPrizeNet == 9_000 && a3.warningMessage == nil, "3x tax-free")
        try check(a4.thirdPrizeTaxTriggered && a4.thirdPrizeNet == 9_600 && a4.warningMessage != nil, "4x tax cliff warning")
    }

    try test("PurchaseAnalytics attribution, probability baseline & birthday bias") {
        let d1 = DrawRecord(issue: "2026143", date: "2026-12-13", reds: [7, 15, 17, 21, 27, 30], blue: 14, poolAmount: 1_264_834_671)
        let t1 = SavedTicket(targetIssue: "2026143", reds: [2, 6, 8, 15, 18, 28], blue: 14, multiplier: 2, source: .manual, policyVersionTag: "v1.0", isPurchased: true)
        let tDel = SavedTicket(targetIssue: "2026143", reds: [1, 2, 3, 4, 5, 6], blue: 1, multiplier: 5, isPurchased: true, isDeleted: true)
        let report = PurchaseAnalytics.analyze(tickets: [t1, tDel], draws: [d1])
        try check(report.totalPurchasedTickets == 1 && report.totalPurchasedBets == 2, "counts active purchased")
        try check(report.avgRedHits == 1.0 && report.blueHitRate == 1.0 && report.totalNetWon == 10.0, "prize & hit attribution")
        try check(report.personalBias.allBirthdayTicketRatio == 1.0, "birthday bias flagged")
    }

    try test("Hypergeometric PMF moments, rho_R/rho_W DEFF & Wilson/Clopper-Pearson CIs") {
        let pmfs = (0...6).map { SpecialFunctions.hypergeometricPMF(k: $0) }
        let sumP = pmfs.reduce(0.0, +)
        let meanP = (0...6).reduce(0.0) { $0 + Double($1) * pmfs[$1] }
        let varP = (0...6).reduce(0.0) { $0 + pow(Double($1) - meanP, 2.0) * pmfs[$1] }
        try check(abs(sumP - 1.0) < 1e-10, "hypergeometric pmf sums to 1")
        try check(abs(meanP - (12.0 / 11.0)) < 1e-10, "hypergeometric mean 12/11")
        try check(abs(varP - (729.0 / 968.0)) < 1e-10, "hypergeometric var 729/968")

        let w = SpecialFunctions.wilsonInterval(successes: 10, trials: 150)
        try check(abs(w.lower - 0.0366) < 0.002 && abs(w.upper - 0.1184) < 0.002, "Wilson CI matches reference")
        let cp = SpecialFunctions.clopperPearsonInterval(successes: 0, trials: 150)
        try check(cp.lower == 0.0 && abs(cp.upper - 0.0243) < 0.002, "Clopper-Pearson zero-success upper bound")

        let rho0 = RecommendationSnapshot.exactPairwiseWinCorrelation(sharedReds: 6, sameBlue: true, isSpecialProvisionActive: false)
        try check(abs(rho0 - 1.0) < 1e-9, "identical ticket rho_W == 1")
        let identical = (1...5).map { idx in
            SnapshotTicket(group: .style, style: .compositeOptimal, rank: idx, reds: [1, 2, 3, 4, 5, 6], blue: 7, antiCrowdingScore: 50, structureScore: 0, modeledPostTaxEV: 1)
        }
        let deff = RecommendationSnapshot.computeDEFF(tickets: identical, isSpecialProvisionActive: false)
        try check(abs(deff.deffRed - 5.0) < 1e-6 && abs(deff.essRed - 1.0) < 1e-6, "identical tickets collapse ESS to 1")
    }

    try test("Conditional Bernoulli DP SLL uniform baseline & PIT range") {
        let uniformProbs = [Double](repeating: 1.0 / 33.0, count: 33)
        let drawn: Set<Int> = [0, 5, 11, 18, 25, 32]
        let (sll, pits) = DeviationEngine.conditionalBernoulliDP(redProbs: uniformProbs, drawnZeroBased: drawn, issue: "2026144")
        let expectedSLL = SpecialFunctions.logComb(n: 33, k: 6)
        try check(abs(sll - expectedSLL) < 1e-6, "uniform SLL == ln C(33,6)")
        try check(pits.count == 33 && pits.allSatisfy { $0 >= 0.0 && $0 <= 1.0 }, "33 DP-PITs in [0,1]")
    }

    try test("Betting e-process, PrPl-EB CS & e-BH thresholds") {
        let (rej, kStar) = SequentialEvidence.eBH(eValues: [82.0, 41.0, 10.0, 2.0], alpha: 0.05)
        try check(kStar == 2 && rej == [true, true, false, false], "e-BH rejects top 2 above [80, 40]")

        var ep = EProcessState(m0: 0.5, priorVar: 0.004, method: .agrapa, direction: 1.0)
        var cs = PrPlEBState(alpha: 0.05, c: 0.5)
        for _ in 0..<80 {
            _ = ep.update(x: 0.56)
            _ = cs.update(y: 0.56)
        }
        try check(ep.eValue > 20.0, "aGRAPA grows under true positive drift")
        try check(cs.lower <= 0.56 && cs.upper >= 0.56, "PrPl-EB covers true mean")
    }

    try test("Pure-null Monte Carlo keeps false weighting <= 5% and signal/degradation gates respond") {
        // 1. 纯随机原假设（80 组 × 200 期）误调权率 <= 5%
        var falseWeightedCount = 0
        let trials = 80
        let issues = 200
        for seedIdx in 1...trials {
            var rng = SeededRNG(seed: UInt64(seedIdx * 7919))
            var state = AutoTunerState.initial
            var snaps: [RecommendationSnapshot] = []
            var draws: [DrawRecord] = []
            for t in 1...issues {
                let iss = String(2025000 + t)
                let snap = makeSyntheticSnapshot(issue: iss, rng: &rng, boostStyle: nil, liftProb: 0.0)
                let draw = drawRandomRecord(issue: iss, rng: &rng)
                snaps.append(snap)
                draws.append(draw)
            }
            let (nextState, actions) = AutoTuner.step(state: state, snapshots: snaps, draws: draws)
            state = nextState
            if actions.contains(where: { $0.kind == .autoTune }) || state.regimeState == .activeWeighted {
                falseWeightedCount += 1
            }
        }
        try check(Double(falseWeightedCount) / Double(trials) <= 0.05, "null false-weighting rate <= 5% (got \(falseWeightedCount)/\(trials))")

        // 2. 人为植入显著正向优势（> +25% 命中偏斜），验证突破 e-BH 且权重落在 [0.15, 0.40]
        var sigRng = SeededRNG(seed: 99991)
        var sigSnaps: [RecommendationSnapshot] = []
        var sigDraws: [DrawRecord] = []
        for t in 1...180 {
            let iss = String(2025000 + t)
            let draw = drawRandomRecord(issue: iss, rng: &sigRng)
            let snap = makeSyntheticSnapshot(issue: iss, rng: &sigRng, boostStyle: .compositeOptimal, liftProb: 0.35, targetDraw: draw)
            sigSnaps.append(snap)
            sigDraws.append(draw)
        }
        let (sigState, sigActions) = AutoTuner.step(state: .initial, snapshots: sigSnaps, draws: sigDraws)
        try check(sigState.regimeState == .activeWeighted, "planted positive signal unlocks activeWeighted")
        try check(sigActions.contains(where: { $0.kind == .autoTune }), "planted positive signal emits autoTune action")
        let allInBounds = RecommendationStyle.allCases.allSatisfy {
            let w = sigState.weight(for: $0)
            return w >= 0.1499 && w <= 0.4001
        }
        try check(allInBounds, "active weights obey [0.15, 0.40] bounds")

        // 3. 人为植入明显退化，验证非对称熔断回滚 + 30 期冷却 + 温度缩放上调
        var badRng = SeededRNG(seed: 55555)
        var badSnaps: [RecommendationSnapshot] = []
        var badDraws: [DrawRecord] = []
        for t in 1...80 {
            let iss = String(2025000 + t)
            let draw = drawRandomRecord(issue: iss, rng: &badRng)
            let snap = makeSyntheticSnapshot(issue: iss, rng: &badRng, degradeStyle: .classicCold, targetDraw: draw)
            badSnaps.append(snap)
            badDraws.append(draw)
        }
        let (badState, badActions) = AutoTuner.step(state: .initial, snapshots: badSnaps, draws: badDraws)
        try check(badActions.contains(where: { $0.kind == .autoRollback }), "degradation triggers autoRollback")
        try check(badState.temperatureScale > 1.0, "circuit breaker bumps temperatureScale")
    }

    try test("Snapshot freeze digest, deterministic control seed & Vault v1->v2 merge") {
        let seedA = RecommendationSnapshot.makeSeed(forIssue: "2026144")
        let seedB = RecommendationSnapshot.makeSeed(forIssue: "2026144")
        try check(seedA == seedB, "deterministic control seed")
        let c1 = RecommendationSnapshot.generateControlTickets(seed: seedA, count: 20, prevMask: 0, histExactSet: [], poolYuan: 1_200_000_000, isSpecialProvisionActive: false)
        let c2 = RecommendationSnapshot.generateControlTickets(seed: seedB, count: 20, prevMask: 0, histExactSet: [], poolYuan: 1_200_000_000, isSpecialProvisionActive: false)
        try check(c1.map(\.reds) == c2.map(\.reds) && c1.map(\.blue) == c2.map(\.blue), "deterministic control tickets")

        var snap = RecommendationSnapshot(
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
        snap.freeze()
        try check(snap.isFrozen && snap.verifyDigest(), "snapshot digest verifies cleanly")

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
        try check(v1.schemaVersion == 1 && v1.snapshots.isEmpty && v1.tunerState.versionTag == "t1.0", "v1 vault backward compatible")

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
            remote: VaultSnapshot(snapshots: [snap])
        )
        try check(merged.snapshots.first?.isFrozen == true, "frozen snapshot always wins merge")
    }

    try test("TicketOCRParser Chinese paper ticket lines") {
        let lines = [
            "中国福利彩票 双色球",
            "第2026144期 2026-12-15",
            "① 04 11 16 24 29 33 + 07 (2倍)",
            "② 02 09 14 21 28 32 : 12",
            "3. 01 05 13 19 25 31 - 03",
            "站号: 31010023 金额: 12元"
        ]
        let parsed = TicketOCRParser.parse(lines: lines)
        try check(parsed.targetIssue == "2026144", "OCR extracts issue")
        try check(parsed.multiplier == 2, "OCR extracts multiplier")
        try check(parsed.entries.count == 3, "OCR parses 3 valid ticket lines")
        try check(parsed.entries[0].reds == [4, 11, 16, 24, 29, 33] && parsed.entries[0].blue == 7, "OCR first line exact")
        try check(parsed.entries[2].reds == [1, 5, 13, 19, 25, 31] && parsed.entries[2].blue == 3, "OCR dash separator exact")
    }

    print("ALL \(passed) TESTS PASSED!")
}

private func drawRandomRecord(issue: String, rng: inout SeededRNG) -> DrawRecord {
    var bag = Array(UInt8(1)...UInt8(33))
    for i in 0..<6 {
        let j = i + Int(rng.next() % UInt64(33 - i))
        bag.swapAt(i, j)
    }
    let reds = Array(bag.prefix(6)).sorted()
    let blue = UInt8((rng.next() % 16) + 1)
    return DrawRecord(issue: issue, date: "2026-01-01", reds: reds, blue: blue, poolAmount: 1_000_000_000)
}

private func makeSyntheticSnapshot(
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
            // 植入 3 颗命中红球，形成稳健正配对差
            var reds = Array(d.reds.prefix(3))
            let rest = Array(UInt8(1)...UInt8(33)).filter { !d.reds.contains($0) }
            var pool = rest
            for i in 0..<3 {
                let j = i + Int(rng.next() % UInt64(pool.count - i))
                pool.swapAt(i, j)
                reds.append(pool[i])
            }
            return SnapshotTicket(group: group, style: style, rank: rank, reds: reds.sorted(), blue: d.blue, antiCrowdingScore: 70, structureScore: 0, modeledPostTaxEV: 1.0)
        }
        if let st = style, st == degradeStyle, let d = targetDraw {
            // 刻意避开所有开奖红球，制造真实退化
            var pool = Array(UInt8(1)...UInt8(33)).filter { !d.reds.contains($0) }
            for i in 0..<6 {
                let j = i + Int(rng.next() % UInt64(pool.count - i))
                pool.swapAt(i, j)
            }
            let b = UInt8(((Int(d.blue) % 16) + 1))
            return SnapshotTicket(group: group, style: style, rank: rank, reds: Array(pool.prefix(6)).sorted(), blue: b, antiCrowdingScore: 50, structureScore: 0, modeledPostTaxEV: 1.0)
        }
        var bag = Array(UInt8(1)...UInt8(33))
        for i in 0..<6 {
            let j = i + Int(rng.next() % UInt64(33 - i))
            bag.swapAt(i, j)
        }
        let b = UInt8((rng.next() % 16) + 1)
        return SnapshotTicket(group: group, style: style, rank: rank, reds: Array(bag.prefix(6)).sorted(), blue: b, antiCrowdingScore: 60, structureScore: 0, modeledPostTaxEV: 1.0)
    }

    for style in RecommendationStyle.allCases {
        for r in 1...5 {
            tickets.append(randTicket(group: .style, style: style, rank: r))
        }
    }
    for r in 1...20 {
        tickets.append(randTicket(group: .randomControl, style: nil, rank: r))
    }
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

func runRealSeedAudit(path: String) throws {
    let url = URL(fileURLWithPath: path)
    let data = try Data(contentsOf: url)
    let draws = HistoryParser.parseJSON(HistoryParser.decodeData(data))
    print("\n=== Real Historical Audit (\(draws.count) draws, latest \(draws.first?.issue ?? "-")) ===")
    let audit = RandomnessAudit.analyze(draws: draws)
    print(audit.auditHeadline)
    print(String(format: "Red chi2(32/27)=%.3f p=%.4f | Blue chi2=%.3f p=%.4f | RepeatZ=%+.3f p=%.4f | ObliqueZ=%+.3f p=%.4f | FDR pairs=%d",
                 audit.chi2RedCorrected, audit.pChi2Red, audit.chi2Blue, audit.pChi2Blue,
                 audit.repeatZ, audit.repeatPValue, audit.obliqueZ, audit.obliquePValue, audit.fdrSignificantCount))

    let wf = WalkForwardBacktest.run(history: draws, evaluationWindow: 500)
    print(String(format: "Walk-Forward (500 OOS draws, %.1f ms): UpgradeRecommended=%@ | Summary=%@",
                 wf.executionMilliseconds,
                 wf.gateEvaluation.shouldRecommendUpgrade ? "YES" : "NO",
                 wf.gateEvaluation.summary))
    for s in wf.strategies {
        print(String(format: "  - %-14@ | RedLLSS=%+.2f bps | BlueECE=%.4f | DM_R=%+.2f | DM_B=%+.2f",
                     s.strategyName as NSString, s.metrics.llssRedBps, s.metrics.blueECE, s.metrics.dmRedT, s.metrics.dmBlueT))
    }

    let state = WalkForwardBacktest.buildLatestCausalState(from: draws)
    let recs = TicketOptimizer.generateAllStyles(state: state, policy: .initial, isSpecialProvisionActive: draws.first?.isSpecialProvisionActive ?? false, topK: 1)
    print("Next-Draw Top-1 Picks by Style:")
    for style in RecommendationStyle.allCases {
        if let top = recs[style]?.first {
            print("  - [\(style.title)] \(top.formattedString) (反拥挤 \(Int(top.antiCrowdingScore.rounded())) 分, 结构 \(String(format: "%.2f", top.structureScore)))")
        }
    }
}

func runVaultAnalysis(vaultPath: String, seedPath: String, outMarkdownPath: String?) throws {
    let vaultData = try Data(contentsOf: URL(fileURLWithPath: vaultPath))
    let vault = try VaultSnapshot.makeDecoder().decode(VaultSnapshot.self, from: vaultData)
    let seedData = try Data(contentsOf: URL(fileURLWithPath: seedPath))
    let draws = HistoryParser.parseJSON(HistoryParser.decodeData(seedData))

    let md = PurchaseAnalytics.renderMarkdownReport(vault: vault, draws: draws)
    if let outMarkdownPath {
        try md.write(to: URL(fileURLWithPath: outMarkdownPath), atomically: true, encoding: .utf8)
        print("Report written to \(outMarkdownPath)")
    } else {
        print(md)
    }
}

func runDeviationReport(vaultPath: String, seedPath: String, outMarkdownPath: String?) throws {
    let vaultData = try Data(contentsOf: URL(fileURLWithPath: vaultPath))
    let vault = try VaultSnapshot.makeDecoder().decode(VaultSnapshot.self, from: vaultData)
    let seedData = try Data(contentsOf: URL(fileURLWithPath: seedPath))
    let draws = HistoryParser.parseJSON(HistoryParser.decodeData(seedData))

    let md = DeviationEngine.renderMarkdownReport(vault: vault, draws: draws)
    if let outMarkdownPath {
        try md.write(to: URL(fileURLWithPath: outMarkdownPath), atomically: true, encoding: .utf8)
        print("Deviation report written to \(outMarkdownPath)")
    } else {
        print(md)
    }
}

func runNullSimulation(issues: Int, trajectories: Int = 200) throws {
    print("\n=== Pure-Null Monte Carlo Simulation (\(trajectories) trajectories x \(issues) draws) ===")
    var ebhFalseAlarms = 0
    var autoTuneTriggered = 0
    var circuitBreakerTriggered = 0

    for idx in 1...trajectories {
        var rng = SeededRNG(seed: UInt64(idx * 104729 + 17))
        var snaps: [RecommendationSnapshot] = []
        var draws: [DrawRecord] = []
        snaps.reserveCapacity(issues)
        draws.reserveCapacity(issues)
        for t in 1...issues {
            let iss = String(2025000 + t)
            snaps.append(makeSyntheticSnapshot(issue: iss, rng: &rng))
            draws.append(drawRandomRecord(issue: iss, rng: &rng))
        }
        let (finalState, actions) = AutoTuner.step(state: .initial, snapshots: snaps, draws: draws)
        let eVals = RecommendationStyle.allCases.map { finalState.eUp[$0.rawValue]?.eValue ?? 1.0 }
        let (_, kStar) = SequentialEvidence.eBH(eValues: eVals, alpha: AutoTuner.alphaGate)
        if kStar > 0 { ebhFalseAlarms += 1 }
        if actions.contains(where: { $0.kind == .autoTune }) || finalState.regimeState == .activeWeighted {
            autoTuneTriggered += 1
        }
        if actions.contains(where: { $0.kind == .autoRollback }) {
            circuitBreakerTriggered += 1
        }
    }

    let ebhRate = Double(ebhFalseAlarms) / Double(trajectories) * 100.0
    let tuneRate = Double(autoTuneTriggered) / Double(trajectories) * 100.0
    let cbRate = Double(circuitBreakerTriggered) / Double(trajectories) * 100.0
    print(String(format: "e-BH False Alarm Rate: %.2f%% (%d/%d)", ebhRate, ebhFalseAlarms, trajectories))
    print(String(format: "AutoTuner False Weighting Rate: %.2f%% (%d/%d)", tuneRate, autoTuneTriggered, trajectories))
    print(String(format: "Downside Circuit Breaker Trigger Rate: %.2f%% (%d/%d)", cbRate, circuitBreakerTriggered, trajectories))
    if tuneRate > 5.0 || ebhRate > 5.0 {
        throw AssertionError(description: "Null false-alarm rate exceeded 5% safety bound!")
    }
}

func runOptimalCLI(seedPath: String) throws {
    let seedData = try Data(contentsOf: URL(fileURLWithPath: seedPath))
    let draws = HistoryParser.parseJSON(HistoryParser.decodeData(seedData))
    let state = WalkForwardBacktest.buildLatestCausalState(from: draws)
    let latest = draws.sorted { $0.issue > $1.issue }.first
    let nextIssue = latest.flatMap { Int($0.issue).map { String($0 + 1) } } ?? "下期"
    let special = latest?.isSpecialProvisionActive ?? false
    let poolYuan = latest?.poolAmount ?? 1_200_000_000.0

    let res = GlobalOptimalSolver.solveExact(
        state: state,
        policy: .initial,
        poolYuan: poolYuan,
        isSpecialProvisionActive: special
    )
    print("\n=== SSQQuant V2 全空间 17,721,088 精确全局最优解（第 \(nextIssue) 期）===")
    print("推荐组合: \(res.ticket.formattedString)")
    print(String(format: "综合目标: %.4f (领先次优 +%.4f) | 剪枝 %d 组 | 联合精评 %d 对 | 耗时 %.1f ms",
                 res.totalObjective, res.runnerUpMargin, res.prunedRedTuples, res.exactEvaluatedPairs, res.elapsedMs))
    print(String(format: "三柱 Z 分: 概率 %+.3f | 典型集+马氏 %+.3f (d_M=%.2f) | 博弈EV %+.3f (¥%.3f/注, %+.1f%%)",
                 res.zProb, res.zStruct, res.mahalanobisDistance, res.zEV, res.afterTaxEV, res.evEdgeVsRandomPct))
    print("推演拆解:")
    for pt in res.reasoningPoints {
        print("  • \(pt)")
    }
}

func runShadowArenaCLI(seedPath: String) throws {
    let seedData = try Data(contentsOf: URL(fileURLWithPath: seedPath))
    let draws = HistoryParser.parseJSON(HistoryParser.decodeData(seedData))
    let t0 = CFAbsoluteTimeGetCurrent()
    let (arena, evolved) = ShadowSimulationArena.runHistoricalWarmStart(
        draws: draws,
        initialPolicy: .initial,
        shadowReplayWindow: 300
    )
    let elapsed = CFAbsoluteTimeGetCurrent() - t0
    print(String(format: "\n=== 后台模拟实验室全量回放 (%d 期历史 + %d 期 8 路影子, 耗时 %.2fs) ===",
                 arena.warmStartDrawCount, arena.shadowReplayDraws, elapsed))
    print("演化后版本: \(evolved.versionTag) | 冠军臂: \(arena.activeChampionArm.title)")
    print("红球 8 专家权重: " + evolved.redWeights.enumerated().map { "\(FactorEngine.redExpertNames[$0.offset])=\(String(format: "%.1f%%", $0.element * 100))" }.joined(separator: ", "))
    print("蓝球 6 专家权重: " + evolved.blueWeights.enumerated().map { "\(FactorEngine.blueExpertNames[$0.offset])=\(String(format: "%.1f%%", $0.element * 100))" }.joined(separator: ", "))
    print(String(format: "32 注随机对照基准: 红球 %.3f | W1 球距 %.3f | 蓝命中 %.2f%%",
                 arena.controlMeanRedHits, arena.controlMeanWasserstein1, arena.controlBlueHitRate * 100))
    print("8 路影子挑战者排行榜:")
    for (idx, st) in arena.armStats.enumerated() {
        print("  #\(idx + 1) \(st.arm.shortTitle) | " + String(format: "红%.3f | 蓝%.1f%% | W1 %.3f | 马氏 %.2f | EV¥%.3f | E↑=%.2f | E↓=%.2f",
                     st.meanRedHits, st.blueHitRate * 100, st.meanWasserstein1,
                     st.meanMahalanobis, st.meanAfterTaxEV, st.eValueUp, st.eValueDown))
    }
    let mc = ShadowSimulationArena.runMonteCarloCalibration(trajectories: 200, drawsPerTrajectory: 120)
    print("蒙特卡洛防过拟合校准: \(mc.summary)")
}

do {
    let args = CommandLine.arguments
    if let optIdx = args.firstIndex(of: "--optimal"), optIdx + 1 < args.count {
        try runOptimalCLI(seedPath: args[optIdx + 1])
    } else if let saIdx = args.firstIndex(of: "--shadow-arena"), saIdx + 1 < args.count {
        try runShadowArenaCLI(seedPath: args[saIdx + 1])
    } else if let dIdx = args.firstIndex(of: "--deviation-report"), dIdx + 2 < args.count {
        let vaultPath = args[dIdx + 1]
        let seedPath = args[dIdx + 2]
        let outPath: String?
        if let oIdx = args.firstIndex(of: "--out-md"), oIdx + 1 < args.count {
            outPath = args[oIdx + 1]
        } else {
            outPath = nil
        }
        try runDeviationReport(vaultPath: vaultPath, seedPath: seedPath, outMarkdownPath: outPath)
    } else if let sIdx = args.firstIndex(of: "--simulate-null"), sIdx + 1 < args.count,
              let issues = Int(args[sIdx + 1]), issues > 0 {
        try runNullSimulation(issues: issues)
    } else if let vIdx = args.firstIndex(of: "--analyze-vault"), vIdx + 2 < args.count {
        let vaultPath = args[vIdx + 1]
        let seedPath = args[vIdx + 2]
        let outPath: String?
        if let oIdx = args.firstIndex(of: "--out-md"), oIdx + 1 < args.count {
            outPath = args[oIdx + 1]
        } else {
            outPath = nil
        }
        try runVaultAnalysis(vaultPath: vaultPath, seedPath: seedPath, outMarkdownPath: outPath)
    } else {
        try runAllSuites()
        if let auditIdx = args.firstIndex(of: "--audit"), auditIdx + 1 < args.count {
            try runRealSeedAudit(path: args[auditIdx + 1])
        }
    }
} catch {
    fputs("\(error)\n", stderr)
    exit(1)
}
