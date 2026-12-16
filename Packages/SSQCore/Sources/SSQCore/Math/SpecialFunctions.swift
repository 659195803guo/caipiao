import Foundation
import CryptoKit

/// 零第三方依赖数值特殊函数与确定性 RNG
public enum SpecialFunctions {
    /// 正则化上不完全伽马函数 Q(a, x) = P(chi^2(2a) >= 2x)
    /// 采用分段级数展开 (x < a + 1) + 修正 Lentz 连分式 (x >= a + 1)，全分位区间精度 < 1e-12
    public static func upperIncompleteGammaQ(a: Double, x: Double) -> Double {
        if x <= 0.0 { return 1.0 }
        if a <= 0.0 { return 0.0 }
        if x < a + 1.0 {
            return max(0.0, min(1.0, 1.0 - lowerGammaSeriesP(a: a, x: x)))
        } else {
            return max(0.0, min(1.0, upperGammaContinuedFractionQ(a: a, x: x)))
        }
    }

    private static func lowerGammaSeriesP(a: Double, x: Double) -> Double {
        let eps = 1e-14
        let maxIter = 500
        let (gln, _) = Foundation.lgamma(a)
        var ap = a
        var sum = 1.0 / a
        var del = sum
        for _ in 0..<maxIter {
            ap += 1.0
            del *= x / ap
            sum += del
            if abs(del) < abs(sum) * eps {
                return sum * exp(-x + a * log(x) - gln)
            }
        }
        return sum * exp(-x + a * log(x) - gln)
    }

    private static func upperGammaContinuedFractionQ(a: Double, x: Double) -> Double {
        let eps = 1e-14
        let fpmin = 1e-300
        let maxIter = 500
        let (gln, _) = Foundation.lgamma(a)
        var b = x + 1.0 - a
        var c = 1.0 / fpmin
        var d = 1.0 / max(abs(b), fpmin)
        if b < 0 { d = -d }
        var h = d
        for i in 1...maxIter {
            let an = -Double(i) * (Double(i) - a)
            b += 2.0
            d = an * d + b
            if abs(d) < fpmin { d = fpmin }
            c = b + an / c
            if abs(c) < fpmin { c = fpmin }
            d = 1.0 / d
            let del = d * c
            h *= del
            if abs(del - 1.0) <= eps {
                break
            }
        }
        return exp(-x + a * log(x) - gln) * h
    }

    /// Wilson-Hilferty 立方根近似卡方右尾概率（供轻量化对照）
    public static func wilsonHilfertyPValue(chi2: Double, df: Double) -> Double {
        if chi2 <= 0 || df <= 0 { return 1.0 }
        let k = 2.0 / (9.0 * df)
        let z = (pow(chi2 / df, 1.0 / 3.0) - (1.0 - k)) / sqrt(k)
        return 0.5 * erfc(z / sqrt(2.0))
    }

    /// 标准正态双侧检验 p 值
    public static func normalTwoSidedPValue(z: Double) -> Double {
        erfc(abs(z) / sqrt(2.0))
    }

    /// 截面 Winsorized Z-score 截断标准化至 [-clip, +clip]
    public static func winsorizedZ(_ values: [Double], clip: Double = 3.0) -> [Double] {
        guard !values.isEmpty else { return [] }
        let n = Double(values.count)
        let mean = values.reduce(0.0, +) / n
        let variance = values.reduce(0.0) { acc, v in
            let d = v - mean
            return acc + d * d
        } / n
        let sd = sqrt(variance)
        if sd < 1e-12 {
            return [Double](repeating: 0.0, count: values.count)
        }
        return values.map { max(-clip, min(clip, ($0 - mean) / (sd + 1e-12))) }
    }

    /// Log-Sum-Exp 数值稳定 Softmax
    public static func stableSoftmax(_ logits: [Double], tau: Double = 1.0) -> [Double] {
        guard !logits.isEmpty else { return [] }
        let safeTau = max(tau, 1e-6)
        let scaled = logits.map { $0 / safeTau }
        let maxVal = scaled.max() ?? 0.0
        let exps = scaled.map { exp($0 - maxVal) }
        let sumExp = exps.reduce(0.0, +)
        if sumExp <= 0 || !sumExp.isFinite {
            let uniform = 1.0 / Double(logits.count)
            return [Double](repeating: uniform, count: logits.count)
        }
        return exps.map { $0 / sumExp }
    }

    /// 组合对数 ln C(n, k)
    public static func logComb(n: Int, k: Int) -> Double {
        guard k >= 0 && k <= n else { return -.infinity }
        if k == 0 || k == n { return 0.0 }
        return lgamma(Double(n + 1)) - lgamma(Double(k + 1)) - lgamma(Double(n - k + 1))
    }

    /// 精确超几何分布 PMF: P(X = k) for Hypergeom(N, K, n)
    public static func hypergeometricPMF(k: Int, N: Int = 33, K: Int = 6, n: Int = 6) -> Double {
        let minK = max(0, n + K - N)
        let maxK = min(n, K)
        guard k >= minK && k <= maxK else { return 0.0 }
        let logP = logComb(n: K, k: k) + logComb(n: N - K, k: n - k) - logComb(n: N, k: n)
        return exp(logP)
    }

    /// Wilson 得分区间
    public static func wilsonInterval(
        successes: Int,
        trials: Int,
        z: Double = 1.959963984540054
    ) -> (lower: Double, upper: Double) {
        guard trials > 0 else { return (0.0, 1.0) }
        let n = Double(trials)
        let p = max(0.0, min(1.0, Double(successes) / n))
        let z2 = z * z
        let denom = 1.0 + z2 / n
        let center = (p + z2 / (2.0 * n)) / denom
        let half = (z / denom) * sqrt(max(0.0, p * (1.0 - p) / n + z2 / (4.0 * n * n)))
        return (max(0.0, center - half), min(1.0, center + half))
    }

    /// Clopper-Pearson 精确二项置信区间（基于精确二项尾概率二分反转）
    public static func clopperPearsonInterval(
        successes: Int,
        trials: Int,
        alpha: Double = 0.05
    ) -> (lower: Double, upper: Double) {
        guard trials > 0 else { return (0.0, 1.0) }
        let x = max(0, min(trials, successes))
        func binomUpperTail(p: Double, kStart: Int) -> Double {
            if p <= 0.0 { return kStart <= 0 ? 1.0 : 0.0 }
            if p >= 1.0 { return 1.0 }
            let lp = log(p)
            let lq = log(1.0 - p)
            var s = 0.0
            for k in kStart...trials {
                s += exp(logComb(n: trials, k: k) + Double(k) * lp + Double(trials - k) * lq)
            }
            return min(1.0, s)
        }
        func binomLowerTail(p: Double, kEnd: Int) -> Double {
            if p <= 0.0 { return 1.0 }
            if p >= 1.0 { return kEnd >= trials ? 1.0 : 0.0 }
            let lp = log(p)
            let lq = log(1.0 - p)
            var s = 0.0
            for k in 0...kEnd {
                s += exp(logComb(n: trials, k: k) + Double(k) * lp + Double(trials - k) * lq)
            }
            return min(1.0, s)
        }
        let lower: Double
        if x == 0 {
            lower = 0.0
        } else {
            var lo = 0.0
            var hi = Double(x) / Double(trials)
            for _ in 0..<60 {
                let mid = 0.5 * (lo + hi)
                if binomUpperTail(p: mid, kStart: x) < alpha * 0.5 {
                    lo = mid
                } else {
                    hi = mid
                }
            }
            lower = 0.5 * (lo + hi)
        }
        let upper: Double
        if x == trials {
            upper = 1.0
        } else {
            var lo = Double(x) / Double(trials)
            var hi = 1.0
            for _ in 0..<60 {
                let mid = 0.5 * (lo + hi)
                if binomLowerTail(p: mid, kEnd: x) < alpha * 0.5 {
                    hi = mid
                } else {
                    lo = mid
                }
            }
            upper = 0.5 * (lo + hi)
        }
        return (lower, upper)
    }

    /// 标准正态 CDF Φ(x)
    public static func normalCDF(_ x: Double) -> Double {
        0.5 * erfc(-x / sqrt(2.0))
    }

    /// Acklam 标准正态逆 CDF Φ⁻¹(p)（精度 < 1e-9）
    public static func normalInverseCDF(_ p: Double) -> Double {
        let clamped = max(1e-15, min(1.0 - 1e-15, p))
        let a = [-3.969683028665376e+01, 2.209460984245205e+02, -2.759285104469687e+02,
                 1.383577518672690e+02, -3.066479806614716e+01, 2.506628277459239e+00]
        let b = [-5.447609879822406e+01, 1.615858368580409e+02, -1.556989798598866e+02,
                 6.680131188771972e+01, -1.328068155288572e+01]
        let c = [-7.784894002430293e-03, -3.223964580411365e-01, -2.400758277161838e+00,
                 -2.549732539343734e+00, 4.374664141464968e+00, 2.938163982698783e+00]
        let d = [7.784695709041462e-03, 3.224671290700398e-01, 2.445134137142996e+00, 3.754408661907416e+00]
        let pLow = 0.02425
        let pHigh = 1.0 - pLow
        if clamped < pLow {
            let q = sqrt(-2.0 * log(clamped))
            return (((((c[0]*q + c[1])*q + c[2])*q + c[3])*q + c[4])*q + c[5]) /
                   ((((d[0]*q + d[1])*q + d[2])*q + d[3])*q + 1.0)
        } else if clamped <= pHigh {
            let q = clamped - 0.5
            let r = q * q
            return (((((a[0]*r + a[1])*r + a[2])*r + a[3])*r + a[4])*r + a[5]) * q /
                   (((((b[0]*r + b[1])*r + b[2])*r + b[3])*r + b[4])*r + 1.0)
        } else {
            let q = sqrt(-2.0 * log(1.0 - clamped))
            return -(((((c[0]*q + c[1])*q + c[2])*q + c[3])*q + c[4])*q + c[5]) /
                    ((((d[0]*q + d[1])*q + d[2])*q + d[3])*q + 1.0)
        }
    }

    /// Pearson 卡方拟合优度 p 值
    public static func chiSquareGOFPValue(observed: [Double], expected: [Double]) -> Double {
        let count = min(observed.count, expected.count)
        guard count >= 2 else { return 1.0 }
        var chi2 = 0.0
        var validBins = 0
        for i in 0..<count where expected[i] > 1e-12 {
            let d = observed[i] - expected[i]
            chi2 += (d * d) / expected[i]
            validBins += 1
        }
        let df = validBins - 1
        guard df >= 1 else { return 1.0 }
        return upperIncompleteGammaQ(a: Double(df) * 0.5, x: chi2 * 0.5)
    }

    /// Benjamini-Hochberg FDR 校正 q 值
    public static func bhFDRAdjustedPValues(_ pValues: [Double]) -> [Double] {
        let m = pValues.count
        guard m > 0 else { return [] }
        let sorted = pValues.enumerated().sorted { $0.element < $1.element }
        var adjusted = [Double](repeating: 1.0, count: m)
        var runningMin = 1.0
        for rankDesc in stride(from: m - 1, through: 0, by: -1) {
            let origIdx = sorted[rankDesc].offset
            let p = sorted[rankDesc].element
            let q = min(runningMin, p * Double(m) / Double(rankDesc + 1))
            runningMin = min(1.0, q)
            adjusted[origIdx] = runningMin
        }
        return adjusted
    }

    /// Holm 逐步下降多重比较校正
    public static func holmRejected(_ pValues: [Double], alpha: Double = 0.05) -> [Bool] {
        let k = pValues.count
        guard k > 0 else { return [] }
        let indexed = pValues.enumerated().sorted { $0.element < $1.element }
        var rejected = [Bool](repeating: false, count: k)
        for (rank, item) in indexed.enumerated() {
            if item.element <= alpha / Double(k - rank) {
                rejected[item.offset] = true
            } else {
                break
            }
        }
        return rejected
    }

    /// SHA-256 十六进制摘要（用于期前快照固化与确定性对照组种子）
    public static func sha256Hex(_ data: Data) -> String {
        let digest = SHA256.hash(data: data)
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    public static func sha256UInt64(_ string: String) -> UInt64 {
        let digest = SHA256.hash(data: Data(string.utf8))
        var val: UInt64 = 0
        for byte in digest.prefix(8) {
            val = (val << 8) | UInt64(byte)
        }
        return val == 0 ? 1 : val
    }
}

/// 可复现 SplitMix64 + Xoshiro256** 伪随机数生成器（用于蒙特卡洛测试与确定性采样）
public struct SeededRNG: RandomNumberGenerator, Sendable {
    private var state: (UInt64, UInt64, UInt64, UInt64)

    public init(seed: UInt64) {
        var sm = seed
        func nextSplitMix() -> UInt64 {
            sm &+= 0x9e37_79b9_7f4a_7c15
            var z = sm
            z = (z ^ (z >> 30)) &* 0xbf58_476d_1ce4_e5b9
            z = (z ^ (z >> 27)) &* 0x94d0_49bb_1331_11eb
            return z ^ (z >> 31)
        }
        self.state = (nextSplitMix(), nextSplitMix(), nextSplitMix(), nextSplitMix())
    }

    public mutating func next() -> UInt64 {
        let result = rotl(state.1 &* 5, 7) &* 9
        let t = state.1 << 17
        state.2 ^= state.0
        state.3 ^= state.1
        state.1 ^= state.2
        state.0 ^= state.3
        state.2 ^= t
        state.3 = rotl(state.3, 45)
        return result
    }

    public mutating func nextUniform() -> Double {
        // 53-bit precision uniform in (0, 1)
        let u = Double(next() >> 11) * (1.0 / 9007199254740992.0)
        return max(1e-15, min(1.0 - 1e-15, u))
    }

    private func rotl(_ x: UInt64, _ k: Int) -> UInt64 {
        (x << k) | (x >> (64 - k))
    }
}
