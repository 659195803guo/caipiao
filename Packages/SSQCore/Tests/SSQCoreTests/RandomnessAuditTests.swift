import Foundation
import Testing
@testable import SSQCore

private func generatePureRandomHistory(count: Int, seed: UInt64) -> [DrawRecord] {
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

@Suite("Randomness Audit & Monte Carlo Calibration Tests")
struct RandomnessAuditTests {
    @Test("32/27 red chi2 correction & 5/176 BH-FDR yields zero false pairs on pure random 3500 draws")
    func pureRandomCalibration() {
        let history = generatePureRandomHistory(count: 3500, seed: 20261215)
        let report = RandomnessAudit.analyze(draws: history, qFDR: 0.10, alphaGlobal: 0.05)

        #expect(report.drawCount == 3500)
        // 32/27 修正后 528 对红球在纯随机种子下 BH-FDR (q=0.10) 应几乎全部被过滤（此处种子下严格为 0）
        #expect(report.fdrSignificantCount == 0)
        #expect(report.bonferroniSignificantCount == 0)
        #expect(report.pChi2Red > 0.01 && report.pChi2Red < 0.99)
        #expect(report.pChi2Blue > 0.01 && report.pChi2Blue < 0.99)

        // 多次蒙特卡洛验证 32/27 修正红球卡方均值接近理论自由度 32.0
        var sumChi2 = 0.0
        let trials = 60
        for s in 1...trials {
            let h = generatePureRandomHistory(count: 600, seed: UInt64(1000 + s))
            let rep = RandomnessAudit.analyze(draws: h)
            sumChi2 += rep.chi2RedCorrected
        }
        let meanChi2 = sumChi2 / Double(trials)
        #expect(meanChi2 > 28.0 && meanChi2 < 36.0)
    }

    @Test("Right-censored Kaplan-Meier eliminates zero survival artifact on extreme cold streak")
    func kaplanMeierRightCensoring() {
        // 构造一个蓝球仅在早期出现，随后连续遗漏 100 期（远超历史上任何已完结最大间隔 5 期）
        var draws: [DrawRecord] = []
        for t in 0..<110 {
            let blue: UInt8 = (t < 10 && t % 2 == 0) ? 16 : UInt8(1 + (t % 15))
            draws.append(DrawRecord(
                issue: String(format: "%07d", 2020001 + t),
                date: "2020-01-01",
                reds: [1, 2, 3, 4, 5, 6],
                blue: blue
            ))
        }
        let report = RandomnessAudit.analyze(draws: draws)
        let stat16 = report.blueStats.first { $0.number == 16 }!
        #expect(stat16.currentOmission == 101)
        // 加入右删失风险集后绝不会崩溃或为 0
        #expect(stat16.kmSurvival > 0.0 && stat16.kmSurvival.isFinite)
    }
}
