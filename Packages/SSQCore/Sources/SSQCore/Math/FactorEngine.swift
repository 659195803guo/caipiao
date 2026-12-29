import Foundation

/// 严格因果增量统计状态机 V2（严禁未来函数泄露）
/// 维护：频次/遗漏/多尺度EWMA/经验生存风险表/一阶马尔可夫/FDR-PMI共现图/尾128期频谱窗口/尾数模3/11维马氏协方差
public struct CausalRunningState: Sendable, Equatable {
    public private(set) var drawCount: Int = 0
    public private(set) var redCounts = [Int](repeating: 0, count: 33)
    public private(set) var blueCounts = [Int](repeating: 0, count: 16)
    public private(set) var redOmissions = [Int](repeating: 0, count: 33)
    public private(set) var blueOmissions = [Int](repeating: 0, count: 16)

    // 经验离散生存风险率（遗漏桶：红 0..30，蓝 0..45）
    public static let redHazardMaxBucket = 30
    public static let blueHazardMaxBucket = 45
    public private(set) var redOmissionAtRisk = [Int](repeating: 0, count: 31)
    public private(set) var redOmissionHits = [Int](repeating: 0, count: 31)
    public private(set) var blueOmissionAtRisk = [Int](repeating: 0, count: 46)
    public private(set) var blueOmissionHits = [Int](repeating: 0, count: 46)

    // 双尺度 EWMA：短期 (0.94/0.96) + 中期 (0.985)
    public private(set) var redEWMA: [Double]
    public private(set) var redEWMAMedium: [Double]
    public private(set) var blueEWMA: [Double]
    public private(set) var blueEWMAMedium: [Double]
    public let lambdaRed: Double
    public let lambdaBlue: Double
    public let lambdaMedium: Double = 0.985

    // 尾数 mod 10 与模 3 同余类动量 EWMA
    public private(set) var redTailEWMA: [Double]
    public private(set) var redMod3EWMA: [Double]

    // 尾 128 期历史窗口（供滞后 1-6 自相关与 DFT 频谱收缩）
    public static let spectralWindowSize = 128
    public private(set) var recentRedMasks: [UInt64] = []
    public private(set) var recentBlues: [UInt8] = []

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

    // 11 维历史开奖结构马氏协方差模型
    public private(set) var mahalanobis = EmpiricalMahalanobisModel()

    public private(set) var prevRedMask: UInt64 = 0
    public private(set) var prevAdjMask: UInt64 = 0
    public private(set) var prevRedsZeroBased: [UInt8] = []
    public private(set) var prevBlueZeroBased: UInt8 = 255
    public private(set) var histExactSet: Set<UInt64> = []

    public init(lambdaRed: Double = 0.94, lambdaBlue: Double = 0.96) {
        self.lambdaRed = lambdaRed
        self.lambdaBlue = lambdaBlue
        self.redEWMA = [Double](repeating: 6.0 / 33.0, count: 33)
        self.redEWMAMedium = [Double](repeating: 6.0 / 33.0, count: 33)
        self.blueEWMA = [Double](repeating: 1.0 / 16.0, count: 16)
        self.blueEWMAMedium = [Double](repeating: 1.0 / 16.0, count: 16)
        self.redTailEWMA = [Double](repeating: 0.6, count: 10)
        self.redMod3EWMA = [Double](repeating: 2.0, count: 3)
        self.recentRedMasks.reserveCapacity(Self.spectralWindowSize)
        self.recentBlues.reserveCapacity(Self.spectralWindowSize)
    }

    public mutating func ingest(_ draw: DrawRecord, refreshFDR: Bool = true) {
        let mask = draw.redMask
        let zReds = draw.redsZeroBased
        let zBlue = draw.blueZeroBased

        // 1. 先基于 t-1 状态统计当期一阶马尔可夫转移与经验生存风险命中（严格因果）
        if drawCount > 0 {
            for i in 0..<33 {
                let bit = UInt64(1) << UInt64(i)
                let hit = (mask & bit) != 0
                let bucket = min(Self.redHazardMaxBucket, redOmissions[i])
                redOmissionAtRisk[bucket] += 1
                if hit { redOmissionHits[bucket] += 1 }

                if (prevRedMask & bit) != 0 {
                    redPrevAppear[i] += 1
                    if hit { redRepHits[i] += 1 }
                } else if (prevAdjMask & bit) != 0 {
                    redPrevAdjAppear[i] += 1
                    if hit { redDiagHits[i] += 1 }
                }
            }
            let pb = Int(prevBlueZeroBased)
            for j in 0..<16 {
                let bucket = min(Self.blueHazardMaxBucket, blueOmissions[j])
                blueOmissionAtRisk[bucket] += 1
                if j == Int(zBlue) { blueOmissionHits[bucket] += 1 }
            }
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

        // 2. 更新 11 维经验马氏协方差（使用更新前的 prevRedMask 严格因果计算重号数）
        let metrics = MacroStructure.extractMetrics(redsOneBased: draw.reds, mask: mask, prevMask: prevRedMask)
        mahalanobis.ingest(vector: metrics.featureVector())

        // 3. 更新频次、遗漏、双尺度 EWMA、尾数/模3同余、共现与历史原号集
        drawCount += 1
        histExactSet.insert(mask)

        var tailHits = [Double](repeating: 0.0, count: 10)
        var mod3Hits = [Double](repeating: 0.0, count: 3)
        for r in draw.reds {
            tailHits[Int(r % 10)] += 1.0
            mod3Hits[Int(r % 3)] += 1.0
        }
        for t in 0..<10 {
            redTailEWMA[t] = lambdaRed * redTailEWMA[t] + (1.0 - lambdaRed) * tailHits[t]
        }
        for m in 0..<3 {
            redMod3EWMA[m] = lambdaRed * redMod3EWMA[m] + (1.0 - lambdaRed) * mod3Hits[m]
        }

        for i in 0..<33 {
            let bit = UInt64(1) << UInt64(i)
            let hit = (mask & bit) != 0
            if hit {
                redCounts[i] += 1
                redOmissions[i] = 0
                redEWMA[i] = lambdaRed * redEWMA[i] + (1.0 - lambdaRed) * 1.0
                redEWMAMedium[i] = lambdaMedium * redEWMAMedium[i] + (1.0 - lambdaMedium) * 1.0
            } else {
                redOmissions[i] += 1
                redEWMA[i] = lambdaRed * redEWMA[i]
                redEWMAMedium[i] = lambdaMedium * redEWMAMedium[i]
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
                blueEWMAMedium[j] = lambdaMedium * blueEWMAMedium[j] + (1.0 - lambdaMedium) * 1.0
            } else {
                blueOmissions[j] += 1
                blueEWMA[j] = lambdaBlue * blueEWMA[j]
                blueEWMAMedium[j] = lambdaMedium * blueEWMAMedium[j]
            }
        }

        recentRedMasks.append(mask)
        if recentRedMasks.count > Self.spectralWindowSize {
            recentRedMasks.removeFirst(recentRedMasks.count - Self.spectralWindowSize)
        }
        recentBlues.append(zBlue)
        if recentBlues.count > Self.spectralWindowSize {
            recentBlues.removeFirst(recentBlues.count - Self.spectralWindowSize)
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

/// 模块二 V2：8 维红球 + 6 维蓝球多范式数学专家标准化与对数线性概率融合引擎
public enum FactorEngine {
    public static let redExpertNames = [
        "均匀锚点", "多尺度贝叶斯", "生存遗漏风险", "全量均值回归",
        "马尔可夫转移", "FDR共现亲和", "频谱自相关", "尾数模3同余"
    ]
    public static let blueExpertNames = [
        "均匀锚点", "多尺度贝叶斯", "生存遗漏风险", "全量均值回归",
        "马尔可夫转移", "频谱自相关"
    ]

    /// James-Stein 经验贝叶斯收缩：若向量符合高维白噪声（||z||^2 <= K-2），自动收缩归零防过拟合
    public static func jamesSteinShrink(_ z: [Double]) -> [Double] {
        let k = z.count
        guard k >= 4 else { return z }
        let normSq = z.reduce(0.0) { $0 + $1 * $1 }
        if normSq <= 1e-12 { return z }
        let factor = max(0.0, 1.0 - Double(k - 2) / normSq)
        return z.map { $0 * factor }
    }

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

        // k=0: Minimax 显式均匀锚点
        let f0 = [Double](repeating: 0.0, count: 33)

        // k=1: 多尺度 Dirichlet-Multinomial 贝叶斯后验（全量 alpha=330 + 中窗 0.985 + 短窗 0.94）
        let wMed = 1.0 / (1.0 - state.lambdaMedium)
        let wShort = 1.0 / (1.0 - state.lambdaRed)
        let rawMultiBayes: [Double] = (0..<33).map { i in
            let pLong = (10.0 + Double(state.redCounts[i])) / (330.0 + 6.0 * T)
            let pMed = (3.0 + state.redEWMAMedium[i] * wMed) / (99.0 + 6.0 * wMed)
            let pShort = (3.0 + state.redEWMA[i] * wShort) / (99.0 + 6.0 * wShort)
            return 0.35 * log(max(1e-9, pLong)) + 0.35 * log(max(1e-9, pMed)) + 0.30 * log(max(1e-9, pShort))
        }
        let f1 = SpecialFunctions.winsorizedZ(rawMultiBayes)

        // k=2: 经验离散生存遗漏风险率（M0=80，无真实超额风险时平缓收敛常数）
        let rawHazard: [Double] = (0..<33).map { i in
            let b = min(CausalRunningState.redHazardMaxBucket, state.redOmissions[i])
            let hits = Double(state.redOmissionHits[b])
            let atRisk = Double(state.redOmissionAtRisk[b])
            return (hits + 80.0 * p0) / (atRisk + 80.0)
        }
        let f2 = SpecialFunctions.winsorizedZ(rawHazard)

        // k=3: 全量频率均值回归 (-Z_freq, 截断至 [-3, +3])
        let f3 = (0..<33).map { i in
            let z = (Double(state.redCounts[i]) - T * p0) / sdFreq
            return max(-3.0, min(3.0, -z))
        }

        // k=4: 经验贝叶斯一阶马尔可夫转移（重号 + 斜连 r±1, M0=500）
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

        // k=5: BH-FDR 门控配对 PMI 共现亲和度（休眠专家）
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

        // k=6: 尾 128 期滞后 1-6 自相关 + DFT 相位投影（James-Stein 收缩防白噪声）
        let nSpec = state.recentRedMasks.count
        var rawSpectral = [Double](repeating: 0.0, count: 33)
        if nSpec >= 32 {
            let maxLag = 6
            let invVar = 1.0 / max(1e-6, p0 * (1.0 - p0))
            for i in 0..<33 {
                let bit = UInt64(1) << UInt64(i)
                var pred = 0.0
                for lag in 1...maxLag {
                    var sumCov = 0.0
                    let pairs = nSpec - lag
                    for t in lag..<nSpec {
                        let yt = (state.recentRedMasks[t] & bit) != 0 ? 1.0 : 0.0
                        let yl = (state.recentRedMasks[t - lag] & bit) != 0 ? 1.0 : 0.0
                        sumCov += (yt - p0) * (yl - p0)
                    }
                    let rho = (sumCov / Double(pairs)) * invVar
                    let lastVal = (state.recentRedMasks[nSpec - lag] & bit) != 0 ? (1.0 - p0) : (-p0)
                    pred += rho * lastVal / Double(lag)
                }
                rawSpectral[i] = pred * sqrt(Double(nSpec))
            }
        }
        let f6 = jamesSteinShrink(SpecialFunctions.winsorizedZ(rawSpectral))

        // k=7: 尾数 (mod 10) 与模 3 同余类多尺度后验
        let tailSum = max(1e-6, state.redTailEWMA.reduce(0.0, +))
        let mod3Sum = max(1e-6, state.redMod3EWMA.reduce(0.0, +))
        let rawResidue: [Double] = (0..<33).map { i in
            let num = i + 1
            let tailP = state.redTailEWMA[num % 10] / tailSum
            let mod3P = state.redMod3EWMA[num % 3] / mod3Sum
            return 0.55 * (tailP - 0.10) + 0.45 * (mod3P - 1.0 / 3.0)
        }
        let f7 = SpecialFunctions.winsorizedZ(rawResidue)

        var wVec = PolicyVersion.migrateRedWeights(weights)
        if !coocActive {
            wVec[5] = 0.0
        }
        let wSum = max(1e-12, wVec.reduce(0.0, +))
        wVec = wVec.map { $0 / wSum }

        let effectiveTau = tau * max(0.5, temperatureScale)
        let factors = [f0, f1, f2, f3, f4, f5, f6, f7]
        let probs: [Double]
        if useLinearPool {
            var mixed = [Double](repeating: 0.0, count: 33)
            for k in 0..<8 where wVec[k] > 0 {
                let expertDist = SpecialFunctions.stableSoftmax(factors[k], tau: effectiveTau)
                for i in 0..<33 {
                    mixed[i] += wVec[k] * expertDist[i]
                }
            }
            probs = mixed
        } else {
            var logits = [Double](repeating: 0.0, count: 33)
            for k in 0..<8 where wVec[k] > 0 {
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

        // k=1: 多尺度 Dirichlet-Multinomial 贝叶斯后验
        let wMed = 1.0 / (1.0 - state.lambdaMedium)
        let wShort = 1.0 / (1.0 - state.lambdaBlue)
        let rawMultiBayes: [Double] = (0..<16).map { j in
            let pLong = (10.0 + Double(state.blueCounts[j])) / (160.0 + T)
            let pMed = (3.0 + state.blueEWMAMedium[j] * wMed) / (48.0 + wMed)
            let pShort = (3.0 + state.blueEWMA[j] * wShort) / (48.0 + wShort)
            return 0.40 * log(max(1e-9, pLong)) + 0.35 * log(max(1e-9, pMed)) + 0.25 * log(max(1e-9, pShort))
        }
        let f1 = SpecialFunctions.winsorizedZ(rawMultiBayes)

        // k=2: 经验离散生存遗漏风险率 (M0=60)
        let rawHazard: [Double] = (0..<16).map { j in
            let b = min(CausalRunningState.blueHazardMaxBucket, state.blueOmissions[j])
            let hits = Double(state.blueOmissionHits[b])
            let atRisk = Double(state.blueOmissionAtRisk[b])
            return (hits + 60.0 * p0) / (atRisk + 60.0)
        }
        let f2 = SpecialFunctions.winsorizedZ(rawHazard)

        // k=3: 全量冷偏均值回归
        let f3 = (0..<16).map { j in
            let z = (Double(state.blueCounts[j]) - T * p0) / sdFreq
            return max(-3.0, min(3.0, -z))
        }

        // k=4: 一阶马尔可夫转移（启用此前已计数但未消费的 blueRepHits / blueDiagHits, M0=240）
        let pb = Int(state.prevBlueZeroBased)
        let rawMarkov: [Double] = (0..<16).map { j in
            if pb < 16 {
                if j == pb {
                    return (Double(state.blueRepHits[j]) + 240.0 * p0) / (Double(state.bluePrevAppear[j]) + 240.0) - p0
                } else if abs(j - pb) == 1 {
                    return (Double(state.blueDiagHits[j]) + 240.0 * p0) / (Double(state.bluePrevAdjAppear[j]) + 240.0) - p0
                }
            }
            return 0.0
        }
        let f4 = SpecialFunctions.winsorizedZ(rawMarkov)

        // k=5: 尾 128 期蓝球自相关 + 奇偶/大小动量（James-Stein 收缩）
        let nSpec = state.recentBlues.count
        var rawSpectral = [Double](repeating: 0.0, count: 16)
        if nSpec >= 32 {
            let maxLag = 4
            let invVar = 1.0 / max(1e-6, p0 * (1.0 - p0))
            for j in 0..<16 {
                var pred = 0.0
                for lag in 1...maxLag {
                    var sumCov = 0.0
                    let pairs = nSpec - lag
                    for t in lag..<nSpec {
                        let yt = (Int(state.recentBlues[t]) == j) ? 1.0 : 0.0
                        let yl = (Int(state.recentBlues[t - lag]) == j) ? 1.0 : 0.0
                        sumCov += (yt - p0) * (yl - p0)
                    }
                    let rho = (sumCov / Double(pairs)) * invVar
                    let lastVal = (Int(state.recentBlues[nSpec - lag]) == j) ? (1.0 - p0) : (-p0)
                    pred += rho * lastVal / Double(lag)
                }
                rawSpectral[j] = pred * sqrt(Double(nSpec))
            }
        }
        let f5 = jamesSteinShrink(SpecialFunctions.winsorizedZ(rawSpectral))

        var wVec = PolicyVersion.migrateBlueWeights(weights)
        let wSum = max(1e-12, wVec.reduce(0.0, +))
        wVec = wVec.map { $0 / wSum }

        let effectiveTau = tau * max(0.5, temperatureScale)
        let factors = [f0, f1, f2, f3, f4, f5]
        let probs: [Double]
        if useLinearPool {
            var mixed = [Double](repeating: 0.0, count: 16)
            for k in 0..<6 where wVec[k] > 0 {
                let expertDist = SpecialFunctions.stableSoftmax(factors[k], tau: effectiveTau)
                for j in 0..<16 {
                    mixed[j] += wVec[k] * expertDist[j]
                }
            }
            probs = mixed
        } else {
            var logits = [Double](repeating: 0.0, count: 16)
            for k in 0..<6 where wVec[k] > 0 {
                for j in 0..<16 {
                    logits[j] += wVec[k] * factors[k][j]
                }
            }
            probs = SpecialFunctions.stableSoftmax(logits, tau: effectiveTau)
        }

        return BlueDistributionOutput(probs: probs, factors: factors, effectiveWeights: wVec)
    }

    /// 极冷回补风格专用单号分布（仅融合生存遗漏与冷偏双因子，兼容旧调用）
    public static func computeClassicColdDistributions(
        state: CausalRunningState,
        temperatureScale: Double = 1.0
    ) -> (red: [Double], blue: [Double]) {
        let redOut = computeRedDistribution(
            state: state,
            weights: [0.0, 0.0, 0.50, 0.50, 0.0, 0.0, 0.0, 0.0],
            tau: 8.0,
            temperatureScale: temperatureScale
        )
        let blueOut = computeBlueDistribution(
            state: state,
            weights: [0.0, 0.0, 0.50, 0.50, 0.0, 0.0],
            tau: 8.0,
            temperatureScale: temperatureScale
        )
        return (redOut.probs, blueOut.probs)
    }
}
