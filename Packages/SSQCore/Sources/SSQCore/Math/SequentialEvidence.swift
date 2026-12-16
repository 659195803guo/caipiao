import Foundation

public enum BettingMethod: String, Codable, Sendable, Equatable {
    case agrapa
    case ons
}

/// 任意时刻有效（Anytime-Valid）对数财富下注鞅 e-过程（Ville 不等式）
public struct EProcessState: Codable, Sendable, Equatable {
    public let m0: Double
    public let priorVar: Double
    public let method: BettingMethod
    public let c: Double
    public let priorN: Double
    public let direction: Double // +1.0: 检验 mu > m0；-1.0: 检验 mu < m0

    public var t: Int
    public var logE: Double
    public var maxLogE: Double
    public var sumX: Double
    public var sumSq: Double
    public var lamONS: Double
    public var aONS: Double

    public static let maxLogEBound: Double = log(1e7)

    public init(
        m0: Double = 0.5,
        priorVar: Double = 0.004,
        method: BettingMethod = .agrapa,
        c: Double = 0.5,
        priorN: Double = 5.0,
        direction: Double = 1.0,
        t: Int = 0,
        logE: Double = 0.0,
        maxLogE: Double = 0.0,
        sumX: Double = 0.0,
        sumSq: Double = 0.0,
        lamONS: Double = 0.0,
        aONS: Double = 1.0
    ) {
        self.m0 = m0
        self.priorVar = priorVar
        self.method = method
        self.c = c
        self.priorN = priorN
        self.direction = direction >= 0 ? 1.0 : -1.0
        self.t = t
        self.logE = logE
        self.maxLogE = maxLogE
        self.sumX = sumX
        self.sumSq = sumSq
        self.lamONS = lamONS
        self.aONS = aONS
    }

    public var eValue: Double { exp(logE) }
    public var maxEValue: Double { exp(maxLogE) }
    public var anytimePValue: Double { min(1.0, exp(-maxLogE)) }

    public var evidenceLabel: String {
        let e = eValue
        if e < 5.0 {
            return "无统计证据（视同纯随机）"
        } else if e < 20.0 {
            return "轻微随机波动（未达显著门槛）"
        } else if e < 80.0 {
            return "单项提示，尚未通过多重比较门控"
        } else {
            return "达到高证据量（需结合 e-BH 门控判定）"
        }
    }

    /// 输入有界观测 x in [0, 1]，严格按可预测历史统计量更新对数财富
    @discardableResult
    public mutating func update(x rawX: Double) -> Double {
        let x = max(0.0, min(1.0, rawX))
        let diff = direction * (x - m0)
        let stepFactor: Double

        switch method {
        case .agrapa:
            let denomN = Double(t) + priorN
            let muHat = (sumX + priorN * m0) / denomN
            let vHat = (sumSq + priorN * priorVar) / denomN
            let boundDenom = max(1e-6, direction > 0 ? m0 : (1.0 - m0))
            let maxLam = c / boundDenom
            let rawLam = (direction * (muHat - m0)) / max(vHat, 1e-8)
            let lam = min(max(0.0, rawLam), maxLam)
            stepFactor = 1.0 + lam * diff
        case .ons:
            let scale = max(1e-6, max(m0, 1.0 - m0))
            let g = diff / scale
            stepFactor = 1.0 + lamONS * g
            let z = g / max(stepFactor, 1e-12)
            aONS += z * z
            let etaONS = 2.0 / (2.0 - log(3.0))
            lamONS = min(max(0.0, lamONS + etaONS * z / aONS), c)
        }

        logE = min(Self.maxLogEBound, logE + log(max(stepFactor, 1e-12)))
        maxLogE = max(maxLogE, logE)
        t += 1
        sumX += x
        let dev = x - m0
        sumSq += dev * dev
        return eValue
    }
}

/// Waudby-Smith & Ramdas (2024) Theorem 2 可预测代入经验 Bernstein 置信序列（PrPl-EB CS）
public struct PrPlEBState: Codable, Sendable, Equatable {
    public let alpha: Double
    public let c: Double
    public var t: Int
    public var sumY: Double
    public var sumSqMu: Double
    public var muHat: Double
    public var sigma2Hat: Double
    public var sumLam: Double
    public var sumLamY: Double
    public var sumNuPsi: Double
    public var lower: Double
    public var upper: Double

    public init(alpha: Double = 0.05, c: Double = 0.5) {
        self.alpha = alpha
        self.c = c
        self.t = 0
        self.sumY = 0.0
        self.sumSqMu = 0.0
        self.muHat = 0.5
        self.sigma2Hat = 0.25
        self.sumLam = 0.0
        self.sumLamY = 0.0
        self.sumNuPsi = 0.0
        self.lower = 0.0
        self.upper = 1.0
    }

    @discardableResult
    public mutating func update(y rawY: Double) -> (lower: Double, upper: Double) {
        let y = max(0.0, min(1.0, rawY))
        let tNext = Double(t + 1)
        let lam = min(
            c,
            sqrt(2.0 * log(2.0 / alpha) / max(1e-12, sigma2Hat * tNext * log(1.0 + tNext)))
        )
        let nu = 4.0 * (y - muHat) * (y - muHat)
        let psiE = (-log(max(1e-12, 1.0 - lam)) - lam) / 4.0

        sumLam += lam
        sumLamY += lam * y
        sumNuPsi += nu * psiE

        let center = sumLamY / max(1e-12, sumLam)
        let radius = (log(2.0 / alpha) + sumNuPsi) / max(1e-12, sumLam)
        lower = max(lower, max(0.0, center - radius))
        upper = min(upper, min(1.0, center + radius))

        t += 1
        sumY += y
        muHat = (0.5 + sumY) / Double(t + 1)
        let d = y - muHat
        sumSqMu += d * d
        sigma2Hat = (0.25 + sumSqMu) / Double(t + 1)
        return (lower, upper)
    }

    /// 映射回配对红球命中差 [-6, +6] 尺度（由 u = (d/6 + 1)/2 反解 d = 6*(2*u - 1)）
    public var pairedRedDiffInterval: (lower: Double, upper: Double) {
        (6.0 * (2.0 * lower - 1.0), 6.0 * (2.0 * upper - 1.0))
    }
}

/// 序贯检验、任意依赖 e-BH 多重校正、整期置换检验与 BCa 聚类自助法
public enum SequentialEvidence {
    /// Wang & Ramdas (2022) e-BH：在任意相关性与任意停止时刻下控制 FDR <= alpha
    public static func eBH(eValues: [Double], alpha: Double = 0.05) -> (rejected: [Bool], kStar: Int) {
        let k = eValues.count
        guard k > 0 else { return ([], 0) }
        let indexed = eValues.enumerated().sorted { $0.element > $1.element }
        var kStar = 0
        for (idx, item) in indexed.enumerated() {
            let rank = idx + 1
            if item.element >= Double(k) / (Double(rank) * alpha) {
                kStar = rank
            }
        }
        var rejected = [Bool](repeating: false, count: k)
        if kStar > 0 {
            for i in 0..<kStar {
                rejected[indexed[i].offset] = true
            }
        }
        return (rejected, kStar)
    }

    /// 期内配对符号翻转置换检验（Phipson & Smyth 2010 加一平滑）
    public static func signFlipPermutationPValue(
        pairedDiffs: [Double],
        permutations: Int = 5000,
        twoSided: Bool = false,
        seed: UInt64 = 42
    ) -> Double {
        let n = pairedDiffs.count
        guard n > 0 else { return 1.0 }
        let obs = pairedDiffs.reduce(0.0, +) / Double(n)
        var rng = SeededRNG(seed: seed)
        var extreme = 0
        for _ in 0..<permutations {
            var acc = 0.0
            for d in pairedDiffs {
                acc += (rng.next() & 1) == 0 ? d : -d
            }
            let permMean = acc / Double(n)
            if twoSided {
                if abs(permMean) >= abs(obs) - 1e-12 { extreme += 1 }
            } else {
                if permMean >= obs - 1e-12 { extreme += 1 }
            }
        }
        return Double(1 + extreme) / Double(permutations + 1)
    }

    /// 整期聚类 BCa 自助法 95% 置信区间
    public static func clusterBootstrapBCa(
        values: [Double],
        B: Int = 2000,
        alpha: Double = 0.05,
        seed: UInt64 = 2026
    ) -> (lower: Double, upper: Double) {
        let n = values.count
        guard n >= 2 else {
            let v = values.first ?? 0.0
            return (v, v)
        }
        return clusterBootstrapBCaGeneral(
            count: n,
            stat: { indices in
                var s = 0.0
                for idx in indices { s += values[idx] }
                return s / Double(indices.count)
            },
            B: B,
            alpha: alpha,
            seed: seed
        )
    }

    /// 通用整期聚类 BCa 自助法（支持比率型指标如固定奖 ROI）
    public static func clusterBootstrapBCaGeneral(
        count n: Int,
        stat: ([Int]) -> Double,
        B: Int = 2000,
        alpha: Double = 0.05,
        seed: UInt64 = 2026
    ) -> (lower: Double, upper: Double) {
        guard n >= 2 else {
            let full = stat(Array(0..<n))
            return (full, full)
        }
        let fullIndices = Array(0..<n)
        let thetaHat = stat(fullIndices)
        var rng = SeededRNG(seed: seed)
        var boot = [Double]()
        boot.reserveCapacity(B)
        var sample = [Int](repeating: 0, count: n)
        for _ in 0..<B {
            for i in 0..<n {
                sample[i] = Int(rng.next() % UInt64(n))
            }
            boot.append(stat(sample))
        }
        boot.sort()

        if n < 20 || abs(boot.last! - boot.first!) < 1e-12 {
            let loIdx = max(0, min(B - 1, Int(Double(B) * (alpha * 0.5))))
            let hiIdx = max(0, min(B - 1, Int(Double(B) * (1.0 - alpha * 0.5))))
            return (boot[loIdx], boot[hiIdx])
        }

        let propLess = Double(boot.filter { $0 < thetaHat }.count) / Double(B)
        let clampedProp = min(1.0 - 1.0 / Double(2 * B), max(1.0 / Double(2 * B), propLess))
        let z0 = SpecialFunctions.normalInverseCDF(clampedProp)

        var jack = [Double]()
        jack.reserveCapacity(n)
        for skip in 0..<n {
            var leaveOne = [Int]()
            leaveOne.reserveCapacity(n - 1)
            for j in 0..<n where j != skip { leaveOne.append(j) }
            jack.append(stat(leaveOne))
        }
        let jMean = jack.reduce(0.0, +) / Double(n)
        var sumSq = 0.0
        var sumCube = 0.0
        for jv in jack {
            let d = jMean - jv
            sumSq += d * d
            sumCube += d * d * d
        }
        let denom = 6.0 * pow(sumSq, 1.5)
        let a = denom > 1e-12 ? (sumCube / denom) : 0.0

        func adjQuantile(_ zAlpha: Double) -> Double {
            let num = z0 + zAlpha
            let d = max(1e-6, 1.0 - a * num)
            let p = SpecialFunctions.normalCDF(z0 + num / d)
            let idx = max(0, min(B - 1, Int((p * Double(B - 1)).rounded())))
            return boot[idx]
        }

        let lo = adjQuantile(SpecialFunctions.normalInverseCDF(alpha * 0.5))
        let hi = adjQuantile(SpecialFunctions.normalInverseCDF(1.0 - alpha * 0.5))
        return (min(lo, hi), max(lo, hi))
    }
}
