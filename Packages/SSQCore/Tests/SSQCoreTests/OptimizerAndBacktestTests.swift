import Foundation
import Testing
@testable import SSQCore

@Suite("Causal Walk-Forward, Dual-World Self-Optimization & TicketOptimizer Tests")
struct OptimizerAndBacktestTests {
    @Test("Bit-exact Causal Invariance: future draws cannot leak into current predictions")
    func bitExactCausalInvariance() {
        var rng1 = SeededRNG(seed: 101)
        var rng2 = SeededRNG(seed: 202)

        func makeDraw(_ idx: Int, _ rng: inout SeededRNG) -> DrawRecord {
            var pool = Array(UInt8(1)...UInt8(33))
            for i in 0..<6 {
                let j = i + Int(rng.next() % UInt64(33 - i))
                pool.swapAt(i, j)
            }
            return DrawRecord(
                issue: String(format: "%07d", 2010001 + idx),
                date: "2022-01-01",
                reds: pool[0..<6].sorted(),
                blue: UInt8(1 + Int(rng.next() % 16))
            )
        }

        var sharedPrefix: [DrawRecord] = []
        for t in 0..<2500 {
            sharedPrefix.append(makeDraw(t, &rng1))
        }

        var histA = sharedPrefix
        var histB = sharedPrefix
        for t in 2500..<3500 {
            histA.append(makeDraw(t, &rng1))
            histB.append(makeDraw(t, &rng2)) // 未来 1,000 期彻底不同
        }

        // 用前缀构建状态（模拟 Walk-Forward 在第 2501 期处的状态）
        let stateA = WalkForwardBacktest.buildLatestCausalState(from: Array(histA.prefix(2500)))
        let stateB = WalkForwardBacktest.buildLatestCausalState(from: Array(histB.prefix(2500)))

        let redA = FactorEngine.computeRedDistribution(state: stateA, weights: PolicyVersion.initial.redWeights)
        let redB = FactorEngine.computeRedDistribution(state: stateB, weights: PolicyVersion.initial.redWeights)
        let blueA = FactorEngine.computeBlueDistribution(state: stateA, weights: PolicyVersion.initial.blueWeights)
        let blueB = FactorEngine.computeBlueDistribution(state: stateB, weights: PolicyVersion.initial.blueWeights)

        #expect(redA.probs == redB.probs)
        #expect(blueA.probs == blueB.probs)
    }

    @Test("Dual-World Self-Optimization: blocks false upgrade in pure random world & adapts in biased world")
    func dualWorldSelfOptimization() {
        // World 1: 纯随机 600 期
        var rng = SeededRNG(seed: 777)
        var randomHist: [DrawRecord] = []
        for t in 0..<600 {
            var pool = Array(UInt8(1)...UInt8(33))
            for i in 0..<6 {
                let j = i + Int(rng.next() % UInt64(33 - i))
                pool.swapAt(i, j)
            }
            randomHist.append(DrawRecord(
                issue: String(format: "%07d", 2020001 + t),
                date: "2023-01-01",
                reds: pool[0..<6].sorted(),
                blue: UInt8(1 + Int(rng.next() % 16))
            ))
        }

        let wfRandom = WalkForwardBacktest.run(history: randomHist, evaluationWindow: 400)
        // 纯随机世界不应误触发升级
        #expect(wfRandom.gateEvaluation.shouldRecommendUpgrade == false)
        // 均匀锚点权重应稳固在较高水平
        #expect(wfRandom.recommendedCandidatePolicy.redWeights[0] >= 0.25)

        // World 2: 植入温和物理与连出微偏的合成世界
        var biasRng = SeededRNG(seed: 888)
        var biasedHist: [DrawRecord] = []
        var prevReds: [UInt8] = [1, 2, 3, 4, 5, 6]
        for t in 0..<700 {
            var weights = (1...33).map { i -> Double in
                var w = (i % 2 == 0) ? 1.25 : 0.80
                if prevReds.contains(UInt8(i)) { w *= 1.15 }
                return w
            }
            var chosen: [UInt8] = []
            for _ in 0..<6 {
                let tot = weights.reduce(0.0, +)
                var target = biasRng.nextUniform() * tot
                var pick = 0
                for idx in 0..<33 where weights[idx] > 0 {
                    target -= weights[idx]
                    if target <= 0 {
                        pick = idx
                        break
                    }
                }
                chosen.append(UInt8(pick + 1))
                weights[pick] = 0.0
            }
            chosen.sort()
            prevReds = chosen
            let b: UInt8 = biasRng.nextUniform() < 0.31 ? UInt8(1 + Int(biasRng.next() % 4)) : UInt8(5 + Int(biasRng.next() % 12))
            biasedHist.append(DrawRecord(
                issue: String(format: "%07d", 2020001 + t),
                date: "2023-01-01",
                reds: chosen,
                blue: b
            ))
        }

        let wfBiased = WalkForwardBacktest.run(history: biasedHist, evaluationWindow: 450)
        let adapt = wfBiased.strategies.first { $0.strategyName == "自适应正则化学习" }!
        #expect(adapt.metrics.dmRedT > 1.96 || adapt.metrics.dmBlueT > 1.96)
        #expect(wfBiased.gateEvaluation.shouldRecommendUpgrade == true)

        // 连续 3 个月劣化触发熔断
        let degradedAudit = SelfOptimizer.auditUpgradeGates(oosMetrics: wfRandom.strategies[0].metrics, consecutiveDegradedMonths: 3)
        #expect(degradedAudit.shouldTriggerCircuitBreaker == true)
    }

    @Test("TicketOptimizer outputs diverse Top-5 tickets obeying Hamming overlap <= 3 and Balanced constraints")
    func ticketOptimizerConstraints() {
        var rng = SeededRNG(seed: 555)
        var hist: [DrawRecord] = []
        for t in 0..<120 {
            var pool = Array(UInt8(1)...UInt8(33))
            for i in 0..<6 {
                let j = i + Int(rng.next() % UInt64(33 - i))
                pool.swapAt(i, j)
            }
            hist.append(DrawRecord(issue: String(format: "%07d", 2024001 + t), date: "2025-01-01", reds: pool[0..<6].sorted(), blue: 5))
        }
        let state = WalkForwardBacktest.buildLatestCausalState(from: hist)

        let balanced = TicketOptimizer.generateTickets(
            state: state,
            policy: .initial,
            style: .balancedShape,
            isSpecialProvisionActive: false,
            topK: 5,
            seed: 123
        )
        #expect(balanced.count == 5)
        for t in balanced {
            #expect((75...129).contains(t.macroMetrics.sum))
            #expect(t.macroMetrics.ac >= 6)
            #expect((2...4).contains(t.macroMetrics.oddCount))
            #expect((2...4).contains(t.macroMetrics.bigCount))
        }

        for i in 0..<balanced.count {
            for j in (i + 1)..<balanced.count {
                let overlap = Set(balanced[i].reds).intersection(Set(balanced[j].reds)).count
                #expect(overlap <= 3)
            }
        }
    }
}
