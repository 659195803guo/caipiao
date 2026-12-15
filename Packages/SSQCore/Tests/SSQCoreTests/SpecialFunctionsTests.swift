import Foundation
import Testing
@testable import SSQCore

@Suite("SpecialFunctions Accuracy Tests")
struct SpecialFunctionsTests {
    @Test("upperIncompleteGammaQ precision at df=15 and df=32")
    func gammaQPrecision() {
        // 精确已知参考值：
        // df=2 (a=1): Q(1, x) = exp(-x)
        #expect(abs(SpecialFunctions.upperIncompleteGammaQ(a: 1.0, x: 2.5) - exp(-2.5)) < 1e-13)

        // df=15 (a=7.5): chi2 = 15 (x=7.5) -> P(chi2(15) >= 15) ≈ 0.4514180005...
        // chi2 = 24.995790139728617 (95% quantile, x = 12.497895069864308) -> Q = 0.05
        let q15 = SpecialFunctions.upperIncompleteGammaQ(a: 7.5, x: 24.995790139728617 / 2.0)
        #expect(abs(q15 - 0.05) < 1e-12)

        // df=32 (a=16.0): chi2 = 46.19425952027847 (95% quantile) -> Q = 0.05
        let q32 = SpecialFunctions.upperIncompleteGammaQ(a: 16.0, x: 46.19425952027847 / 2.0)
        #expect(abs(q32 - 0.05) < 1e-12)

        // 极端区间 df=32: series (x < a+1) vs CF (x >= a+1) 分支检查
        // x=10 (chi2=20): P(chi2(32) >= 20) ≈ 0.9512; x=25 (chi2=50): P(chi2(32) >= 50) ≈ 0.0223
        let q32Low = SpecialFunctions.upperIncompleteGammaQ(a: 16.0, x: 10.0)
        let q32High = SpecialFunctions.upperIncompleteGammaQ(a: 16.0, x: 25.0)
        #expect(q32Low > 0.90 && q32Low < 0.99)
        #expect(q32High > 0.01 && q32High < 0.05)
        // Wilson-Hilferty 误差在 1e-3 以内与精确值吻合
        let wh = SpecialFunctions.wilsonHilfertyPValue(chi2: 46.19425952, df: 32.0)
        #expect(abs(wh - q32) < 5e-4)
    }

    @Test("winsorizedZ and stableSoftmax invariants")
    func normalizationAndSoftmax() {
        let zeros = SpecialFunctions.winsorizedZ([5.0, 5.0, 5.0, 5.0])
        #expect(zeros.allSatisfy { $0 == 0.0 })

        var arr = [Double](repeating: 0.0, count: 33)
        arr[0] = 100.0
        let wz = SpecialFunctions.winsorizedZ(arr, clip: 3.0)
        #expect(wz[0] == 3.0)

        let probs = SpecialFunctions.stableSoftmax([1000.0, 1000.0, 1000.0], tau: 15.0)
        #expect(abs(probs.reduce(0.0, +) - 1.0) < 1e-12)
        #expect(abs(probs[0] - 1.0 / 3.0) < 1e-12)
    }
}
