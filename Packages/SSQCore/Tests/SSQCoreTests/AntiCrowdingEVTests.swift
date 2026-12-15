import Foundation
import Testing
@testable import SSQCore

@Suite("AntiCrowding & 2026 Rules Hysteresis Tests")
struct AntiCrowdingEVTests {
    @Test("AntiCrowdingScore separates arithmetic/historical tickets from high-EV spread tickets")
    func antiCrowdingSeparation() {
        let histDraw = DrawRecord(issue: "2026140", date: "2026-12-06", reds: [1, 6, 7, 10, 12, 18], blue: 2)
        let histSet: Set<UInt64> = [histDraw.redMask]

        // 1. 历史原号组合
        let scHist = AntiCrowdingEV.score(
            redsOneBased: [1, 6, 7, 10, 12, 18],
            redMask: histDraw.redMask,
            blueOneBased: 2,
            prevMask: 0,
            histExactSet: histSet
        )
        #expect(scHist < 10.0)

        // 2. 等差数列 + 幸运 8 蓝球（绝不可因等间距拿高分）
        let apReds: [UInt8] = [5, 10, 15, 20, 25, 30]
        let apMask = DrawRecord(issue: "ap", date: "", reds: apReds, blue: 8).redMask
        let scAP = AntiCrowdingEV.score(
            redsOneBased: apReds,
            redMask: apMask,
            blueOneBased: 8,
            prevMask: 0,
            histExactSet: histSet
        )
        #expect(scAP < 15.0)

        // 3. 反大众优解 [04, 14, 20, 25, 32, 33] + 14
        let optReds: [UInt8] = [4, 14, 20, 25, 32, 33]
        let optMask = DrawRecord(issue: "opt", date: "", reds: optReds, blue: 14).redMask
        let scOpt = AntiCrowdingEV.score(
            redsOneBased: optReds,
            redMask: optMask,
            blueOneBased: 14,
            prevMask: 0,
            histExactSet: histSet
        )
        #expect(scOpt > 95.0)
    }

    @Test("EV simulation confirms anti-crowding improves net EV under 2026 rules")
    func evSimulationMonotonicity() {
        let simLow = AntiCrowdingEV.simulateAfterTaxEV(
            antiCrowdingScore: 10.0,
            poolAmountYuan: 1_800_000_000,
            isSpecialProvisionActive: true
        )
        let simHigh = AntiCrowdingEV.simulateAfterTaxEV(
            antiCrowdingScore: 95.0,
            poolAmountYuan: 1_800_000_000,
            isSpecialProvisionActive: true
        )
        #expect(simHigh.totalAfterTaxEV > simHigh.uniformRandomEV)
        #expect(simHigh.totalAfterTaxEV > simLow.totalAfterTaxEV)
        #expect(simHigh.relativeEdgeVsRandomPct > 5.0)
        // 单注 2 元面值下仍小于 2.0 元（严格尊重彩票负期望底线）
        #expect(simHigh.totalAfterTaxEV < 2.0)
    }

    @Test("2026 Feb 1 Fortune Prize hysteresis (15亿 ON / 3亿 OFF) and 20% tax rule")
    func prizeEvaluatorAndHysteresis() {
        let seq: [DrawRecord] = [
            DrawRecord(issue: "2026013", date: "2026-01-29", reds: [1, 2, 3, 4, 5, 6], blue: 1, poolAmount: 1_800_000_000),
            DrawRecord(issue: "2026014", date: "2026-02-01", reds: [1, 2, 3, 4, 5, 6], blue: 1, poolAmount: 1_600_000_000),
            DrawRecord(issue: "2026015", date: "2026-02-03", reds: [1, 2, 3, 4, 5, 6], blue: 1, poolAmount: 800_000_000),
            DrawRecord(issue: "2026016", date: "2026-02-05", reds: [1, 2, 3, 4, 5, 6], blue: 1, poolAmount: 250_000_000),
            DrawRecord(issue: "2026017", date: "2026-02-08", reds: [1, 2, 3, 4, 5, 6], blue: 1, poolAmount: 900_000_000)
        ]
        let evaluated = DrawRecord.applyHysteresisStates(to: seq, descending: false)
        #expect(evaluated[0].isSpecialProvisionActive == false) // 2026013 尚未到 2026014
        #expect(evaluated[1].isSpecialProvisionActive == true)  // 2026014 >= 15亿 开启
        #expect(evaluated[2].isSpecialProvisionActive == true)  // 8亿 处于滞回区间保持开启
        #expect(evaluated[3].isSpecialProvisionActive == false) // 2.5亿 < 3亿 关闭
        #expect(evaluated[4].isSpecialProvisionActive == false) // 9亿 保持关闭直至再次 >= 15亿

        // 福运奖 3+0=5元 仅在特别规定开启时生效
        let fortuneHit = PrizeEvaluator.evaluate(ticketReds: [1, 2, 3, 20, 21, 22], ticketBlue: 10, against: evaluated[2])
        #expect(fortuneHit.tier == .fortune && fortuneHit.netTotal == 5.0)

        let normalNoPrize = PrizeEvaluator.evaluate(ticketReds: [1, 2, 3, 20, 21, 22], ticketBlue: 10, against: evaluated[3])
        #expect(normalNoPrize.tier == .none && normalNoPrize.netTotal == 0.0)

        // 单期三等奖 3000 * 4 = 12,000 > 10,000 全额扣税 20% -> 9,600
        let taxed = PrizeEvaluator.evaluate(ticketReds: [1, 2, 3, 4, 5, 30], ticketBlue: 1, multiplier: 4, against: evaluated[2])
        #expect(taxed.grossTotal == 12_000.0 && taxed.taxAmount == 2_400.0 && taxed.netTotal == 9_600.0)
    }
}
