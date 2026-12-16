import Foundation

/// 严格因果增量统计状态机（严禁未来函数泄露）
public struct CausalRunningState: Sendable, Equatable {
    public private(set) var drawCount: Int = 0
    public private(set) var redCounts = [Int](repeating: 0, count: 33)
    public private(set) var blueCounts = [Int](repeating: 0, count: 16)
    public private(set) var redOmissions = [Int](repeating: 0, count: 33)
    public private(set) var blueOmissions = [Int](repeating: 0, count: 16)

    public private(set) var redEWMA: [Double]
    public private(set) var blueEWMA: [Double]
    public let lambdaRed: Double
    public let lambdaBlue: Double

    // 一阶马尔可夫转移计数（红球重号/斜连，蓝球自转移/斜连）
    public private(set) var redPrevAppear = [Int](repeating: 0, count: 33)
    public private(set) var redRepHits = [Int](repeating: 0, count: 33)
    public private(set) var redPrevAdjAppear = [Int](repeating: 0, count: 33)
    public private(set) var redDiagHits = [Int](repeating: 0, count: 33)

    public private(set) var bluePrevAppear = [Int](repeating: 0, count: 16)
    public private(set) var blueRepHits = [Int](repeating: 0, count: 16)
    public private(set) var bluePrevAdjAppear = [Int](repeating: 0, count: 16)
    public private(set) var blueDiagHits = [Int](repeating: 0, count: 16)

    // 528 对红球共现及 BH-FDR 门控矩阵（按需刷新）
    public private(set) var cooc = [Int](repeating: 0, count: 33 * 33)
    public private(set) var fdrPMIMatrix = [Double](repeating: 0.0, count: 33 * 33)
    public private(set) var fdrSignificantCount: Int = 0

    public private(set) var prevRedMask: UInt64 = 0
    public private(set) var prevAdjMask: UInt64 = 0
    public private(set) var prevRedsZeroBased: [UInt8] = []
    public private(set) var prevBlueZeroBased: UInt8 = 255
    public private(set) var histExactSet: Set<UInt64> = []

    public init(lambdaRed: Double = 0.94, lambdaBlue: Double = 0.96) {
        self.lambdaRed = lambdaRed
        self.lambdaBlue = lambdaBlue
        self.redEWMA = [Double](repeating: 6.0 / 33.0, count: 33)
        self.blueEWMA = [Double](repeating: 1.0 / 16.0, count: 16)
    }

    public mutating func ingest(_ draw: DrawRecord, refreshFDR: Bool = true) {
        let mask = draw.redMask
        let zReds = draw.redsZeroBased
        let zBlue = draw.blueZeroBased

        // 1. 先基于 t-1 状态统计当期一阶马尔可夫转移命中
        if drawCount > 0 {
            for i in 0..<33 {
                let bit = UInt64(1) << UInt64(i)
                let hit = (mask & bit) != 0
                if (prevRedMask & bit) != 0 {
                    redPrevAppear[i] += 1
                    if hit { redRepHits[i] += 1 }
                } else if (prevAdjMask & bit) != 0 {
                    redPrevAdjAppear[i] += 1
                    if hit { redDiagHits[i] += 1 }
                }
            }
            let pb = Int(prevBlueZeroBased)
            bluePrevAppear[pb] += 1
            if zBlue == prevBlueZeroBased {
                blueRepHits[pb] += 1
            }
            for j in 0..<16 where j != pb && abs(j - pb) == 1 {
                bluePrevAdjAppear[j] += 1
                if Int(zBlue) == j {
                    blueDiagHits[j] += 1
                }
            }
        }

        // 2. 更新频次、遗漏、EWMA、共现与历史原号集
        drawCount += 1
        histExactSet.insert(mask)

        for i in 0..<33 {
            let bit = UInt64(1) << UInt64(i)
            let hit = (mask & bit) != 0
            if hit {
                redCounts[i] += 1
                redOmissions[i] = 0
                redEWMA[i] = lambdaRed * redEWMA[i] + (1.0 - lambdaRed) * 1.0
            } else {
                redOmissions[i] += 1
                redEWMA[i] = lambdaRed * redEWMA[i]
            }
        }

        for i in 0..<6 {
            let r = Int(zReds[i])
            for j in (i + 1)..<6 {
                cooc[r * 33 + Int(zReds[j])] += 1
            }
        }

        for j in 0..<16 {
            if j == Int(zBlue) {
                blueCounts[j] += 1
                blueOmissions[j] = 0
                blueEWMA[j] = lambdaBlue * blueEWMA[j] + (1.0 - lambdaBlue) * 1.0
            } else {
                blueOmissions[j] += 1
                blueEWMA[j] = lambdaBlue * blueEWMA[j]
            }
        }

        prevRedMask = mask
        prevAdjMask = ((mask << 1) | (mask >> 1)) & RandomnessAudit.validRedMask
        prevRedsZeroBased = zReds
        prevBlueZeroBased = zBlue

        if refreshFDR && drawCount >= 20 {
            refreshFDRMatrix()
        }
    }

    public mutating func refreshFDRMatrix(qFDR: Double = 0.10) {
        let T = drawCount
        guard T > 0 else { return }
        let p0 = RandomnessAudit.pairNullProb
        let sdPair = sqrt(Double(T) * p0 * (1.0 - p0))
        var pairs: [(i: Int, j: Int, pVal: Double, pmi: Double)] = []
        pairs.reserveCapacity(528)

        for i in 0..<33 {
            let pi = max(Double(redCounts[i]) / Double(T), 1e-9)
            for j in (i + 1)..<33 {
                let pj = max(Double(redCounts[j]) / Double(T), 1e-9)
                let oij = Double(cooc[i * 33 + j])
                let z = (oij - Double(T) * p0) / max(sdPair, 1e-12)
                let pv = SpecialFunctions.normalTwoSidedPValue(z: z)
                let pij = max(oij / Double(T), 1e-9)
                let pmi = log2(pij / (RandomnessAudit.pmiCorrectionFactor * pi * pj))
                pairs.append((i, j, pv, pmi))
            }
        }
        pairs.sort { $0.pVal < $1.pVal }
        var cutoff = -1
        for k in 0..<pairs.count {
            if pairs[k].pVal <= qFDR * Double(k + 1) / 528.0 {
                cutoff = k
            }
        }

        fdrPMIMatrix = [Double](repeating: 0.0, count: 33 * 33)
        fdrSignificantCount = cutoff + 1
        if cutoff >= 0 {
            for k in 0...cutoff {
                let item = pairs[k]
                fdrPMIMatrix[item.i * 33 + item.j] = item.pmi
                fdrPMIMatrix[item.j * 33 + item.i] = item.pmi
            }
        }
    }
}

public struct RedDistributionOutput: Sendable, Equatable {
    public let probs: [Double]
    public let factors: [[Double]]
    public let effectiveWeights: [Double]
    public let coocActive: Bool
}

public struct BlueDistributionOutput: Sendable, Equatable {
    public let probs: [Double]
    public let factors: [[Double]]
    public let effectiveWeights: [Double]
}

/// 模块二：单号多因子标准化与对数线性概率融合引擎
public enum FactorEngine {
    public static let redExpertNames = [
        "均匀锚点", "全量冷偏", "遗漏分位", "EWMA温热", "马尔可夫转移", "FDR共现亲和"
    ]
    public static let blueExpertNames = [
        "均匀锚点", "全量冷偏", "遗漏分位", "EWMA温热", "全量Dirichlet热偏"
    ]

    public static func computeRedDistribution(
        state: CausalRunningState,
        weights: [Double],
        tau: Double = 15.0,
        useLinearPool: Bool = false,
        temperatureScale: Double = 1.0
    ) -> RedDistributionOutput {
        let T = Double(max(1, state.drawCount))
        let p0 = 6.0 / 33.0
        let sdFreq = max(1e-9, sqrt(T * p0 * (1.0 - p0)))

        // k=0: 显式均匀锚点
        let f0 = [Double](repeating: 0.0, count: 33)

        // k=1: 全量冷号偏离度 (-Z_freq, 截断至 [-3, +3])
        let f1 = (0..<33).map { i in
            let z = (Double(state.redCounts[i]) - T * p0) / sdFreq
            return max(-3.0, min(3.0, -z))
        }

        // k=2: 遗漏分位信号（几何分布 CDF -> Winsorized Z）
        let f2 = SpecialFunctions.winsorizedZ(
            state.redOmissions.map { g in 1.0 - pow(27.0 / 33.0, Double(g + 1)) }
        )

        // k=3: 短期温热动量 (EWMA lambda=0.94 + Dirichlet alpha0=99)
        let wEff = 1.0 / (1.0 - state.lambdaRed)
        let pseudo = state.redEWMA.map { $0 * wEff }
        let denom = 99.0 + pseudo.reduce(0.0, +)
        let f3 = SpecialFunctions.winsorizedZ(pseudo.map { (3.0 + $0) / denom })

        // k=4: 经验贝叶斯一阶马尔可夫转移 (M0=500)
        let rawMarkov: [Double] = (0..<33).map { i in
            let bit = UInt64(1) << UInt64(i)
            if (state.prevRedMask & bit) != 0 {
                return (Double(state.redRepHits[i]) + 500.0 * p0) / (Double(state.redPrevAppear[i]) + 500.0) - p0
            } else if (state.prevAdjMask & bit) != 0 {
                return (Double(state.redDiagHits[i]) + 500.0 * p0) / (Double(state.redPrevAdjAppear[i]) + 500.0) - p0
            }
            return 0.0
        }
        let f4 = SpecialFunctions.winsorizedZ(rawMarkov)

        // k=5: FDR 门控共现亲和度（休眠专家）
        var rawCooc = [Double](repeating: 0.0, count: 33)
        if state.fdrSignificantCount > 0 {
            for rPrev in state.prevRedsZeroBased {
                let rowOff = Int(rPrev) * 33
                for i in 0..<33 {
                    rawCooc[i] += state.fdrPMIMatrix[rowOff + i]
                }
            }
        }
        let f5 = SpecialFunctions.winsorizedZ(rawCooc)
        let coocActive = state.fdrSignificantCount > 0 && f5.contains { abs($0) > 1e-9 }

        var wVec = weights.count == 6 ? weights : PolicyVersion.initial.redWeights
        if !coocActive {
            wVec[5] = 0.0
        }
        let wSum = max(1e-12, wVec.reduce(0.0, +))
        wVec = wVec.map { $0 / wSum }

        let effectiveTau = tau * max(1.0, temperatureScale)
        let factors = [f0, f1, f2, f3, f4, f5]
        let probs: [Double]
        if useLinearPool {
            var mixed = [Double](repeating: 0.0, count: 33)
            for k in 0..<6 where wVec[k] > 0 {
                let expertDist = SpecialFunctions.stableSoftmax(factors[k], tau: effectiveTau)
                for i in 0..<33 {
                    mixed[i] += wVec[k] * expertDist[i]
                }
            }
            probs = mixed
        } else {
            var logits = [Double](repeating: 0.0, count: 33)
            for k in 0..<6 where wVec[k] > 0 {
                for i in 0..<33 {
                    logits[i] += wVec[k] * factors[k][i]
                }
            }
            probs = SpecialFunctions.stableSoftmax(logits, tau: effectiveTau)
        }

        return RedDistributionOutput(probs: probs, factors: factors, effectiveWeights: wVec, coocActive: coocActive)
    }

    public static func computeBlueDistribution(
        state: CausalRunningState,
        weights: [Double],
        tau: Double = 10.0,
        useLinearPool: Bool = false,
        temperatureScale: Double = 1.0
    ) -> BlueDistributionOutput {
        let T = Double(max(1, state.drawCount))
        let p0 = 1.0 / 16.0
        let sdFreq = max(1e-9, sqrt(T * p0 * (1.0 - p0)))

        // k=0: 显式均匀锚点
        let f0 = [Double](repeating: 0.0, count: 16)

        // k=1: 全量冷偏
        let f1 = (0..<16).map { j in
            let z = (Double(state.blueCounts[j]) - T * p0) / sdFreq
            return max(-3.0, min(3.0, -z))
        }

        // k=2: 遗漏分位信号
        let f2 = SpecialFunctions.winsorizedZ(
            state.blueOmissions.map { g in 1.0 - pow(15.0 / 16.0, Double(g + 1)) }
        )

        // k=3: EWMA (lambda=0.96) + Dirichlet (alpha0=48)
        let wEff = 1.0 / (1.0 - state.lambdaBlue)
        let pseudo = state.blueEWMA.map { $0 * wEff }
        let denom = 48.0 + pseudo.reduce(0.0, +)
        let f3 = SpecialFunctions.winsorizedZ(pseudo.map { (3.0 + $0) / denom })

        // k=4: 全量历史 Dirichlet 后验热偏因子 (alpha_full = 160)
        let alphaFull = 160.0
        let f4 = SpecialFunctions.winsorizedZ(
            state.blueCounts.map { (alphaFull / 16.0 + Double($0)) / (alphaFull + T) }
        )

        var wVec = weights.count == 5 ? weights : PolicyVersion.initial.blueWeights
        let wSum = max(1e-12, wVec.reduce(0.0, +))
        wVec = wVec.map { $0 / wSum }

        let effectiveTau = tau * max(1.0, temperatureScale)
        let factors = [f0, f1, f2, f3, f4]
        let probs: [Double]
        if useLinearPool {
            var mixed = [Double](repeating: 0.0, count: 16)
            for k in 0..<5 {
                let expertDist = SpecialFunctions.stableSoftmax(factors[k], tau: effectiveTau)
                for j in 0..<16 {
                    mixed[j] += wVec[k] * expertDist[j]
                }
            }
            probs = mixed
        } else {
            var logits = [Double](repeating: 0.0, count: 16)
            for k in 0..<5 {
                for j in 0..<16 {
                    logits[j] += wVec[k] * factors[k][j]
                }
            }
            probs = SpecialFunctions.stableSoftmax(logits, tau: effectiveTau)
        }

        return BlueDistributionOutput(probs: probs, factors: factors, effectiveWeights: wVec)
    }

    /// 极冷回补风格专用单号分布（仅融合冷偏与遗漏双因子，tau = 8.0）
    public static func computeClassicColdDistributions(
        state: CausalRunningState,
        temperatureScale: Double = 1.0
    ) -> (red: [Double], blue: [Double]) {
        let redOut = computeRedDistribution(
            state: state,
            weights: [0.0, 0.50, 0.50, 0.0, 0.0, 0.0],
            tau: 8.0,
            temperatureScale: temperatureScale
        )
        let blueOut = computeBlueDistribution(
            state: state,
            weights: [0.0, 0.50, 0.50, 0.0, 0.0],
            tau: 8.0,
            temperatureScale: temperatureScale
        )
        return (redOut.probs, blueOut.probs)
    }
}
