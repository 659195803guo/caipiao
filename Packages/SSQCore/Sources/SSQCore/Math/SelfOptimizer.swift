import Foundation

/// 单期严格适当评分损失快照
public struct DrawScoringSample: Sendable, Equatable {
    public let issue: String
    public let redSetCE: Double
    public let redBrier: Double
    public let blueLogLoss: Double
    public let blueBrier: Double
    public let top10RedHits: Int
    public let expectedSumError: Double // sumHat - actualSum
}

public struct UpgradeGateEvaluation: Codable, Sendable, Equatable {
    public let llssGainPassed: Bool
    public let dmSignificancePassed: Bool
    public let blueCalibrationPassed: Bool
    public let macroBiasPassed: Bool
    public let shouldRecommendUpgrade: Bool
    public let shouldTriggerCircuitBreaker: Bool
    public let summary: String
}

public struct WeightTrajectoryPoint: Codable, Sendable, Equatable {
    public let issue: String
    public let redWeights: [Double]
    public let blueWeights: [Double]
}

/// 策略演化结果（含升级门限审计与样本外指标）
public struct EvolutionEvaluation: Sendable, Equatable {
    public let currentVersion: PolicyVersion
    public let candidateVersion: PolicyVersion
    public let gateEvaluation: UpgradeGateEvaluation
    public let monthlyWeightTrajectory: [WeightTrajectoryPoint]
}

/// Discounted Thompson Sampling 高斯共轭后验状态
public struct DiscountedTSState: Codable, Sendable, Equatable {
    public var mean: [Double]
    public var precision: [Double]

    public init(count: Int) {
        self.mean = [Double](repeating: 0.0, count: count)
        self.precision = [Double](repeating: 10.0, count: count)
    }
}

/// 模块五：休眠专家正则化 Hedge / dTS 在线学习 + 严格适当评分规则 + 熔断审计
public enum SelfOptimizer {
    public static let uniformRedSetCE: Double = log(33.0)
    public static let uniformRedBrier: Double = 18.0 / 121.0
    public static let uniformBlueLogLoss: Double = log(16.0)
    public static let uniformBlueBrier: Double = 15.0 / 16.0

    public static let redBounds: [(min: Double, max: Double)] = [
        (0.25, 0.70), (0.02, 0.25), (0.02, 0.25), (0.02, 0.25),
        (0.02, 0.25), (0.02, 0.25), (0.02, 0.25), (0.02, 0.25)
    ]
    public static let blueBounds: [(min: Double, max: Double)] = [
        (0.30, 0.75), (0.03, 0.30), (0.03, 0.30), (0.03, 0.30), (0.03, 0.30), (0.03, 0.30)
    ]

    /// 计算单期红球集合交叉熵 & 多标签 Brier（使用截断钳位防止 log(0)）
    public static func redSetCrossEntropy(probs: [Double], actualRedsOneBased: [UInt8]) -> Double {
        var sumLog = 0.0
        for r in actualRedsOneBased {
            let p = max(1e-12, probs[Int(r - 1)])
            sumLog -= log(p)
        }
        return sumLog / 6.0
    }

    public static func redMultiLabelBrier(probs: [Double], actualRedsOneBased: [UInt8]) -> Double {
        let hitSet = Set(actualRedsOneBased.map { Int($0 - 1) })
        var acc = 0.0
        for i in 0..<33 {
            let pTilde = max(1e-6, min(1.0 - 1e-6, 6.0 * probs[i]))
            let y = hitSet.contains(i) ? 1.0 : 0.0
            let d = pTilde - y
            acc += d * d
        }
        return acc / 33.0
    }

    public static func blueLogLoss(probs: [Double], actualBlueOneBased: UInt8) -> Double {
        let p = max(1e-12, probs[Int(actualBlueOneBased - 1)])
        return -log(p)
    }

    public static func blueBrier(probs: [Double], actualBlueOneBased: UInt8) -> Double {
        let bIdx = Int(actualBlueOneBased - 1)
        var acc = 0.0
        for j in 0..<16 {
            let y = (j == bIdx) ? 1.0 : 0.0
            let d = probs[j] - y
            acc += d * d
        }
        return acc
    }

    public static func topKRedHits(probs: [Double], actualRedsOneBased: [UInt8], k: Int = 10) -> Int {
        let topIndices = probs.enumerated()
            .sorted { $0.element > $1.element }
            .prefix(k)
            .map(\.offset)
        let topSet = Set(topIndices)
        return actualRedsOneBased.reduce(0) { $0 + (topSet.contains(Int($1 - 1)) ? 1 : 0) }
    }

    /// 蓝球 5 等频分箱期望校准误差（ECE_B）
    public static func blueECE(predictions: [([Double], UInt8)], bins: Int = 5) -> Double {
        guard !predictions.isEmpty else { return 0.0 }
        var pairs: [(p: Double, y: Double)] = []
        pairs.reserveCapacity(predictions.count * 16)
        for (probs, actualBlue) in predictions {
            let bIdx = Int(actualBlue - 1)
            for j in 0..<16 {
                pairs.append((probs[j], j == bIdx ? 1.0 : 0.0))
            }
        }
        pairs.sort { $0.p < $1.p }
        let total = pairs.count
        var ece = 0.0
        for b in 0..<bins {
            let start = (b * total) / bins
            let end = ((b + 1) * total) / bins
            if end <= start { continue }
            let slice = pairs[start..<end]
            let cnt = Double(slice.count)
            let meanP = slice.reduce(0.0) { $0 + $1.p } / cnt
            let meanY = slice.reduce(0.0) { $0 + $1.y } / cnt
            ece += (cnt / Double(total)) * abs(meanP - meanY)
        }
        return ece
    }

    /// 休眠专家正则化 Fixed-Share Hedge 月度权重更新
    public static func updateWeightsRegularizedHedge(
        currentW: [Double],
        priorW: [Double],
        batchExcessLoss: [Double],
        activeCounts: [Int],
        bounds: [(min: Double, max: Double)],
        eta: Double = 0.35,
        beta: Double = 0.12
    ) -> [Double] {
        let K = currentW.count
        let activeIdx = (0..<K).filter { activeCounts[$0] > 0 }
        if activeIdx.isEmpty { return currentW }

        var meanLoss = [Double](repeating: 0.0, count: K)
        for k in activeIdx {
            meanLoss[k] = batchExcessLoss[k] / Double(activeCounts[k])
        }

        let actVals = activeIdx.map { meanLoss[$0] }
        let mu = actVals.reduce(0.0, +) / Double(actVals.count)
        let variance = actVals.reduce(0.0) { $0 + ($1 - mu) * ($1 - mu) } / Double(actVals.count)
        let sd = sqrt(variance) + 1e-4

        var wNew = currentW
        for k in activeIdx {
            wNew[k] *= exp(-eta * (meanLoss[k] / sd))
        }
        let s1 = max(1e-12, wNew.reduce(0.0, +))
        wNew = wNew.map { $0 / s1 }

        for k in 0..<K {
            wNew[k] = (1.0 - beta) * wNew[k] + beta * priorW[k]
        }

        return projectToBoxedSimplex(wNew, bounds: bounds)
    }

    /// 备选：遗忘型 Discounted Thompson Sampling 权重更新
    public static func updateWeightsDiscountedTS(
        state: inout DiscountedTSState,
        batchExcessLoss: [Double],
        activeCounts: [Int],
        bounds: [(min: Double, max: Double)],
        gamma: Double = 0.92,
        obsVar: Double = 0.002,
        rng: inout SeededRNG
    ) -> [Double] {
        let K = state.mean.count
        for k in 0..<K where activeCounts[k] > 0 {
            let meanL = batchExcessLoss[k] / Double(activeCounts[k])
            let lambdaObs = Double(activeCounts[k]) / obsVar
            let prevPrec = gamma * state.precision[k]
            let newPrec = prevPrec + lambdaObs
            state.mean[k] = (prevPrec * state.mean[k] + lambdaObs * meanL) / newPrec
            state.precision[k] = newPrec
        }
        // Box-Muller 采样负损失偏好并经 Softmax + 箱式单纯形投影
        var scores = [Double](repeating: 0.0, count: K)
        for k in 0..<K {
            let u1 = rng.nextUniform()
            let u2 = rng.nextUniform()
            let z = sqrt(-2.0 * log(u1)) * cos(2.0 * .pi * u2)
            let sampledLoss = state.mean[k] + z / sqrt(max(1e-6, state.precision[k]))
            scores[k] = -sampledLoss * 25.0
        }
        let probs = SpecialFunctions.stableSoftmax(scores, tau: 1.0)
        return projectToBoxedSimplex(probs, bounds: bounds)
    }

    public static func projectToBoxedSimplex(
        _ weights: [Double],
        bounds: [(min: Double, max: Double)]
    ) -> [Double] {
        var w = weights
        for _ in 0..<12 {
            for k in 0..<w.count {
                w[k] = max(bounds[k].min, min(bounds[k].max, w[k]))
            }
            let s = max(1e-12, w.reduce(0.0, +))
            w = w.map { $0 / s }
        }
        for k in 0..<w.count {
            w[k] = max(bounds[k].min, min(bounds[k].max, w[k]))
        }
        let finalSum = max(1e-12, w.reduce(0.0, +))
        return w.map { $0 / finalSum }
    }

    /// Newey-West HAC 异方差自相关稳健 Diebold-Mariano 单侧检验 t 统计量
    /// d_t = L_baseline - L_candidate (> 0 代表候选模型显著更优)
    public static func dieboldMarianoOneSidedT(lossBaseline: [Double], lossCandidate: [Double]) -> Double {
        let n = min(lossBaseline.count, lossCandidate.count)
        guard n >= 8 else { return 0.0 }
        let d = (0..<n).map { lossBaseline[$0] - lossCandidate[$0] }
        let meanD = d.reduce(0.0, +) / Double(n)
        let h = max(1, Int(pow(Double(n), 1.0 / 3.0)))

        var gamma0 = 0.0
        for val in d {
            let diff = val - meanD
            gamma0 += diff * diff
        }
        gamma0 /= Double(n)

        var longRunVar = gamma0
        for lag in 1...h {
            var cov = 0.0
            for t in lag..<n {
                cov += (d[t] - meanD) * (d[t - lag] - meanD)
            }
            cov /= Double(n)
            let bartlett = 1.0 - Double(lag) / Double(h + 1)
            longRunVar += 2.0 * bartlett * cov
        }
        return meanD / sqrt(max(longRunVar, 1e-16) / Double(n))
    }

    /// 4 项严格升级门限与自动熔断判定
    public static func auditUpgradeGates(
        oosMetrics: OOSMetrics,
        consecutiveDegradedMonths: Int
    ) -> UpgradeGateEvaluation {
        let llssOk = (oosMetrics.llssRedBps > 1.0 && oosMetrics.bssRed > 0.0)
            || (oosMetrics.llssBlueBps > 1.0 && oosMetrics.bssBlue > 0.0)
        let dmOk = oosMetrics.dmRedT >= 1.96 || oosMetrics.dmBlueT >= 1.96
        let eceOk = oosMetrics.blueECE <= 0.015
        let biasOk = abs(oosMetrics.sumBias) <= 2.0

        let shouldUpgrade = llssOk && dmOk && eceOk && biasOk
        let circuitBreaker = consecutiveDegradedMonths >= 3 || oosMetrics.blueECE > 0.025

        let summary: String
        if circuitBreaker {
            summary = "触发安全熔断：样本外损失连续恶化或蓝球校准偏离红线，建议立即回滚至上一稳定版本。"
        } else if shouldUpgrade {
            summary = "全部 4 项样本外门限通过（DM 显著、校准优、LLSS 正增益），可安全升级策略版本。"
        } else {
            summary = "当前开奖高度吻合纯随机过程（未突破显著性门限），引擎自动收敛向均匀锚点以防止过拟合。"
        }

        return UpgradeGateEvaluation(
            llssGainPassed: llssOk,
            dmSignificancePassed: dmOk,
            blueCalibrationPassed: eceOk,
            macroBiasPassed: biasOk,
            shouldRecommendUpgrade: shouldUpgrade,
            shouldTriggerCircuitBreaker: circuitBreaker,
            summary: summary
        )
    }

    public static func nextVersionTag(from current: String) -> String {
        let cleaned = current.trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
        let parts = cleaned.split(separator: ".").compactMap { Int($0) }
        if parts.count == 2 {
            return "v\(parts[0]).\(parts[1] + 1)"
        }
        return "v1.1"
    }
}
