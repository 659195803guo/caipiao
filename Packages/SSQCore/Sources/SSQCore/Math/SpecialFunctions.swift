import Foundation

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
