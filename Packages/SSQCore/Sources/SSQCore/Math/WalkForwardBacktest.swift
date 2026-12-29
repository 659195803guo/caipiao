import Foundation

public struct StrategyBacktestSummary: Codable, Sendable, Equatable, Identifiable {
    public var id: String { strategyName }
    public let strategyName: String
    public let metrics: OOSMetrics
    public let finalRedWeights: [Double]
    public let finalBlueWeights: [Double]
}

public struct MonthlyReviewItem: Codable, Sendable, Equatable, Identifiable {
    public var id: String { periodLabel }
    public let periodLabel: String
    public let drawCount: Int
    public let redSetCE: Double
    public let blueLogLoss: Double
    public let llssRedBps: Double
    public let llssBlueBps: Double
    public let top10RedHitAvg: Double
    public let sumBias: Double
    public let redWeightsAfter: [Double]
    public let blueWeightsAfter: [Double]
}

public struct WalkForwardReport: Codable, Sendable, Equatable {
    public let warmupDraws: Int
    public let evaluatedDraws: Int
    public let strategies: [StrategyBacktestSummary]
    public let monthlyReviews: [MonthlyReviewItem]
    public let recommendedCandidatePolicy: PolicyVersion
    public let gateEvaluation: UpgradeGateEvaluation
    public let executionMilliseconds: Double
}

/// 严格因果防未来函数 Walk-Forward 滚动回测沙盒
public enum WalkForwardBacktest {
    /// 对历史开奖数据执行严格的 Causal Walk-Forward 滚动验证
    /// - Parameters:
    ///   - history: 历史开奖（内部自动按期号升序排序）
    ///   - evaluationWindow: 最近多少期作为样本外评估区（默认 500 期；若总期数不足则自动保留至少 60 期预热）
    ///   - batchLength: 月度迭代批次长度（默认 13 期）
    ///   - algorithm: Hedge（默认）或 Discounted Thompson Sampling
    public static func run(
        history: [DrawRecord],
        currentPolicy: PolicyVersion = .initial,
        evaluationWindow: Int = 500,
        batchLength: Int = 13,
        algorithm: OptimizationAlgorithm = .regularizedHedge,
        seed: UInt64 = 42
    ) -> WalkForwardReport {
        let startClock = Date()
        let asc = history.filter(\.isValid).sorted { $0.issue < $1.issue }
        let T = asc.count
        guard T > 30 else {
            return WalkForwardReport(
                warmupDraws: T,
                evaluatedDraws: 0,
                strategies: [],
                monthlyReviews: [],
                recommendedCandidatePolicy: currentPolicy,
                gateEvaluation: SelfOptimizer.auditUpgradeGates(oosMetrics: .zero, consecutiveDegradedMonths: 0),
                executionMilliseconds: 0
            )
        }

        let evalCount = min(evaluationWindow, max(13, T - max(60, T / 3)))
        let warmupCount = max(15, T - evalCount)

        var causalState = CausalRunningState()
        for t in 0..<warmupCount {
            // 仅在预热末尾刷一次 FDR 以提速，完全零未来函数
            causalState.ingest(asc[t], refreshFDR: t == warmupCount - 1)
        }

        var wAdaptiveRed = PolicyVersion.migrateRedWeights(currentPolicy.redWeights)
        var wAdaptiveBlue = PolicyVersion.migrateBlueWeights(currentPolicy.blueWeights)
        var dtsRed = DiscountedTSState(count: 8)
        var dtsBlue = DiscountedTSState(count: 6)
        var rng = SeededRNG(seed: seed)

        let fixedEqualRed = [Double](repeating: 1.0 / 8.0, count: 8)
        let fixedEqualBlue = [Double](repeating: 1.0 / 6.0, count: 6)
        let coldOnlyRed = [0.0, 0.0, 0.50, 0.50, 0.0, 0.0, 0.0, 0.0]
        let coldOnlyBlue = [0.0, 0.0, 0.50, 0.50, 0.0, 0.0]

        // 累积样本外指标序列（用于 DM 与总体统计）
        struct Accumulator {
            var redCEs: [Double] = []
            var redBriers: [Double] = []
            var blueLLs: [Double] = []
            var blueBriers: [Double] = []
            var top10Hits: [Int] = []
            var sumErrors: [Double] = []
            var blueCalPairs: [([Double], UInt8)] = []
        }

        var accAdaptive = Accumulator()
        var accEqual = Accumulator()
        var accCold = Accumulator()
        var uniformRedCEs: [Double] = []
        var uniformBlueLLs: [Double] = []

        // 月度批次累计（严格使用单专家损失更新 Hedge）
        var batchRedExcess = [Double](repeating: 0.0, count: 8)
        var batchRedActive = [Int](repeating: 0, count: 8)
        var batchBlueExcess = [Double](repeating: 0.0, count: 6)
        var batchBlueActive = [Int](repeating: 0, count: 6)

        var monthRedCEs: [Double] = []
        var monthBlueLLs: [Double] = []
        var monthTop10: [Int] = []
        var monthSumErr: [Double] = []
        var monthStartIssue = asc[warmupCount].issue
        var monthlyReviews: [MonthlyReviewItem] = []
        var degradedStreak = 0

        for idx in warmupCount..<T {
            let draw = asc[idx]

            // 严格仅使用 t-1 状态预测第 t 期
            let outAdaptR = FactorEngine.computeRedDistribution(state: causalState, weights: wAdaptiveRed)
            let outAdaptB = FactorEngine.computeBlueDistribution(state: causalState, weights: wAdaptiveBlue)

            let outEqualR = FactorEngine.computeRedDistribution(state: causalState, weights: fixedEqualRed)
            let outEqualB = FactorEngine.computeBlueDistribution(state: causalState, weights: fixedEqualBlue)

            let outColdR = FactorEngine.computeRedDistribution(state: causalState, weights: coldOnlyRed, tau: 8.0)
            let outColdB = FactorEngine.computeBlueDistribution(state: causalState, weights: coldOnlyBlue, tau: 8.0)

            let actualSum = Double(draw.reds.reduce(0) { $0 + Int($1) })

            func record(_ acc: inout Accumulator, rProbs: [Double], bProbs: [Double]) {
                acc.redCEs.append(SelfOptimizer.redSetCrossEntropy(probs: rProbs, actualRedsOneBased: draw.reds))
                acc.redBriers.append(SelfOptimizer.redMultiLabelBrier(probs: rProbs, actualRedsOneBased: draw.reds))
                acc.blueLLs.append(SelfOptimizer.blueLogLoss(probs: bProbs, actualBlueOneBased: draw.blue))
                acc.blueBriers.append(SelfOptimizer.blueBrier(probs: bProbs, actualBlueOneBased: draw.blue))
                acc.top10Hits.append(SelfOptimizer.topKRedHits(probs: rProbs, actualRedsOneBased: draw.reds, k: 10))
                let expSum = 6.0 * (0..<33).reduce(0.0) { $0 + Double($1 + 1) * rProbs[$1] }
                acc.sumErrors.append(expSum - actualSum)
                acc.blueCalPairs.append((bProbs, draw.blue))
            }

            record(&accAdaptive, rProbs: outAdaptR.probs, bProbs: outAdaptB.probs)
            record(&accEqual, rProbs: outEqualR.probs, bProbs: outEqualB.probs)
            record(&accCold, rProbs: outColdR.probs, bProbs: outColdB.probs)

            let rCE = accAdaptive.redCEs.last ?? SelfOptimizer.uniformRedSetCE
            let bLL = accAdaptive.blueLLs.last ?? SelfOptimizer.uniformBlueLogLoss
            uniformRedCEs.append(SelfOptimizer.uniformRedSetCE)
            uniformBlueLLs.append(SelfOptimizer.uniformBlueLogLoss)

            monthRedCEs.append(rCE)
            monthBlueLLs.append(bLL)
            monthTop10.append(accAdaptive.top10Hits.last ?? 0)
            monthSumErr.append(accAdaptive.sumErrors.last ?? 0.0)

            // 累加各独立专家当期超额 Log-Loss（休眠专家 k=5 若未激活则豁免）
            for k in 0..<8 {
                if k == 5 && !outAdaptR.coocActive { continue }
                let expertProbs = SpecialFunctions.stableSoftmax(outAdaptR.factors[k], tau: 15.0)
                let loss = SelfOptimizer.redSetCrossEntropy(probs: expertProbs, actualRedsOneBased: draw.reds)
                batchRedExcess[k] += (loss - SelfOptimizer.uniformRedSetCE)
                batchRedActive[k] += 1
            }
            for k in 0..<6 {
                let expertProbs = SpecialFunctions.stableSoftmax(outAdaptB.factors[k], tau: 10.0)
                let loss = SelfOptimizer.blueLogLoss(probs: expertProbs, actualBlueOneBased: draw.blue)
                batchBlueExcess[k] += (loss - SelfOptimizer.uniformBlueLogLoss)
                batchBlueActive[k] += 1
            }

            let stepsInEval = idx - warmupCount + 1
            let isBatchEnd = (stepsInEval % batchLength == 0) || (idx == T - 1)
            if isBatchEnd && !monthRedCEs.isEmpty {
                switch algorithm {
                case .regularizedHedge:
                    wAdaptiveRed = SelfOptimizer.updateWeightsRegularizedHedge(
                        currentW: wAdaptiveRed,
                        priorW: PolicyVersion.defaultRedPrior,
                        batchExcessLoss: batchRedExcess,
                        activeCounts: batchRedActive,
                        bounds: SelfOptimizer.redBounds
                    )
                    wAdaptiveBlue = SelfOptimizer.updateWeightsRegularizedHedge(
                        currentW: wAdaptiveBlue,
                        priorW: PolicyVersion.defaultBluePrior,
                        batchExcessLoss: batchBlueExcess,
                        activeCounts: batchBlueActive,
                        bounds: SelfOptimizer.blueBounds
                    )
                case .discountedTS:
                    wAdaptiveRed = SelfOptimizer.updateWeightsDiscountedTS(
                        state: &dtsRed,
                        batchExcessLoss: batchRedExcess,
                        activeCounts: batchRedActive,
                        bounds: SelfOptimizer.redBounds,
                        rng: &rng
                    )
                    wAdaptiveBlue = SelfOptimizer.updateWeightsDiscountedTS(
                        state: &dtsBlue,
                        batchExcessLoss: batchBlueExcess,
                        activeCounts: batchBlueActive,
                        bounds: SelfOptimizer.blueBounds,
                        rng: &rng
                    )
                }

                let mMeanR = monthRedCEs.reduce(0.0, +) / Double(monthRedCEs.count)
                let mMeanB = monthBlueLLs.reduce(0.0, +) / Double(monthBlueLLs.count)
                let mLlssR = (1.0 - mMeanR / SelfOptimizer.uniformRedSetCE) * 10_000.0
                let mLlssB = (1.0 - mMeanB / SelfOptimizer.uniformBlueLogLoss) * 10_000.0
                if mLlssR < -5.0 && mLlssB < -5.0 {
                    degradedStreak += 1
                } else {
                    degradedStreak = 0
                }

                monthlyReviews.append(
                    MonthlyReviewItem(
                        periodLabel: "\(monthStartIssue)–\(draw.issue)",
                        drawCount: monthRedCEs.count,
                        redSetCE: mMeanR,
                        blueLogLoss: mMeanB,
                        llssRedBps: mLlssR,
                        llssBlueBps: mLlssB,
                        top10RedHitAvg: Double(monthTop10.reduce(0, +)) / Double(monthTop10.count),
                        sumBias: monthSumErr.reduce(0.0, +) / Double(monthSumErr.count),
                        redWeightsAfter: wAdaptiveRed,
                        blueWeightsAfter: wAdaptiveBlue
                    )
                )

                batchRedExcess = [Double](repeating: 0.0, count: 8)
                batchRedActive = [Int](repeating: 0, count: 8)
                batchBlueExcess = [Double](repeating: 0.0, count: 6)
                batchBlueActive = [Int](repeating: 0, count: 6)
                monthRedCEs.removeAll(keepingCapacity: true)
                monthBlueLLs.removeAll(keepingCapacity: true)
                monthTop10.removeAll(keepingCapacity: true)
                monthSumErr.removeAll(keepingCapacity: true)
                if idx + 1 < T {
                    monthStartIssue = asc[idx + 1].issue
                }
            }

            // 更新至 t 期，供下一期 t+1 使用（每月刷新一次 528 对 BH-FDR）
            causalState.ingest(draw, refreshFDR: isBatchEnd)
        }

        func buildOOS(_ acc: Accumulator) -> OOSMetrics {
            let n = Double(max(1, acc.redCEs.count))
            let meanR = acc.redCEs.reduce(0.0, +) / n
            let meanRB = acc.redBriers.reduce(0.0, +) / n
            let meanB = acc.blueLLs.reduce(0.0, +) / n
            let meanBB = acc.blueBriers.reduce(0.0, +) / n
            let llssR = (1.0 - meanR / SelfOptimizer.uniformRedSetCE) * 10_000.0
            let llssB = (1.0 - meanB / SelfOptimizer.uniformBlueLogLoss) * 10_000.0
            let bssR = 1.0 - meanRB / SelfOptimizer.uniformRedBrier
            let bssB = 1.0 - meanBB / SelfOptimizer.uniformBlueBrier
            let top10 = Double(acc.top10Hits.reduce(0, +)) / n
            let ece = SelfOptimizer.blueECE(predictions: acc.blueCalPairs)
            let bias = acc.sumErrors.reduce(0.0, +) / n
            let rmse = sqrt(acc.sumErrors.reduce(0.0) { $0 + $1 * $1 } / n)
            let dmR = SelfOptimizer.dieboldMarianoOneSidedT(lossBaseline: uniformRedCEs, lossCandidate: acc.redCEs)
            let dmB = SelfOptimizer.dieboldMarianoOneSidedT(lossBaseline: uniformBlueLLs, lossCandidate: acc.blueLLs)

            return OOSMetrics(
                evaluatedDraws: acc.redCEs.count,
                redSetCrossEntropy: meanR,
                redBrier: meanRB,
                blueLogLoss: meanB,
                blueBrier: meanBB,
                llssRedBps: llssR,
                llssBlueBps: llssB,
                bssRed: bssR,
                bssBlue: bssB,
                top10RedHitAvg: top10,
                blueECE: ece,
                sumBias: bias,
                sumRMSE: rmse,
                dmRedT: dmR,
                dmBlueT: dmB
            )
        }

        let adaptOOS = buildOOS(accAdaptive)
        let equalOOS = buildOOS(accEqual)
        let coldOOS = buildOOS(accCold)
        let gates = SelfOptimizer.auditUpgradeGates(oosMetrics: adaptOOS, consecutiveDegradedMonths: degradedStreak)

        let candidate = PolicyVersion(
            versionTag: SelfOptimizer.nextVersionTag(from: currentPolicy.versionTag),
            redWeights: wAdaptiveRed,
            blueWeights: wAdaptiveBlue,
            antiCrowdingFloor: currentPolicy.antiCrowdingFloor,
            oosMetrics: adaptOOS,
            consecutiveDegradedMonths: degradedStreak,
            note: gates.summary
        )

        let summaries = [
            StrategyBacktestSummary(
                strategyName: "自适应正则化学习",
                metrics: adaptOOS,
                finalRedWeights: wAdaptiveRed,
                finalBlueWeights: wAdaptiveBlue
            ),
            StrategyBacktestSummary(
                strategyName: "均匀随机基准",
                metrics: OOSMetrics(
                    evaluatedDraws: adaptOOS.evaluatedDraws,
                    redSetCrossEntropy: SelfOptimizer.uniformRedSetCE,
                    redBrier: SelfOptimizer.uniformRedBrier,
                    blueLogLoss: SelfOptimizer.uniformBlueLogLoss,
                    blueBrier: SelfOptimizer.uniformBlueBrier,
                    llssRedBps: 0.0,
                    llssBlueBps: 0.0,
                    bssRed: 0.0,
                    bssBlue: 0.0,
                    top10RedHitAvg: 60.0 / 33.0,
                    blueECE: 0.0,
                    sumBias: 0.0,
                    sumRMSE: 21.42,
                    dmRedT: 0.0,
                    dmBlueT: 0.0
                ),
                finalRedWeights: [1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
                finalBlueWeights: [1.0, 0.0, 0.0, 0.0, 0.0, 0.0]
            ),
            StrategyBacktestSummary(
                strategyName: "固定等权融合",
                metrics: equalOOS,
                finalRedWeights: fixedEqualRed,
                finalBlueWeights: fixedEqualBlue
            ),
            StrategyBacktestSummary(
                strategyName: "经典极冷回补",
                metrics: coldOOS,
                finalRedWeights: coldOnlyRed,
                finalBlueWeights: coldOnlyBlue
            )
        ]

        let elapsedMs = Date().timeIntervalSince(startClock) * 1000.0
        return WalkForwardReport(
            warmupDraws: warmupCount,
            evaluatedDraws: adaptOOS.evaluatedDraws,
            strategies: summaries,
            monthlyReviews: monthlyReviews,
            recommendedCandidatePolicy: candidate,
            gateEvaluation: gates,
            executionMilliseconds: elapsedMs
        )
    }

    /// 便捷工具：使用全量历史构建因果运行状态（供实时推理）
    public static func buildLatestCausalState(from history: [DrawRecord]) -> CausalRunningState {
        let asc = history.filter(\.isValid).sorted { $0.issue < $1.issue }
        var state = CausalRunningState()
        for (idx, d) in asc.enumerated() {
            state.ingest(d, refreshFDR: idx == asc.count - 1)
        }
        return state
    }
}
