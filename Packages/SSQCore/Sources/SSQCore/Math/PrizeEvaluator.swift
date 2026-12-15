import Foundation

/// 2026 双色球官方验奖与个税核算引擎（含第 2026014 期特别规定福运奖 3+0=5 元）
public enum PrizeEvaluator {
    public static func evaluate(
        ticketReds: [UInt8],
        ticketBlue: UInt8,
        multiplier: Int = 1,
        against draw: DrawRecord,
        estimatedFirstPrize: Double = 5_500_000.0,
        estimatedSecondPrize: Double = 180_000.0
    ) -> PrizeResult {
        let redHits = Set(ticketReds).intersection(Set(draw.reds)).count
        let blueHit = (ticketBlue == draw.blue)
        let specialActive = draw.isSpecialProvisionActive && draw.issue >= DrawRecord.specialProvisionCutoffIssue
        let mult = max(1, multiplier)

        let tier: PrizeTier
        let perBetGross: Double
        if redHits == 6 && blueHit {
            tier = .first
            perBetGross = estimatedFirstPrize
        } else if redHits == 6 {
            tier = .second
            perBetGross = estimatedSecondPrize
        } else if redHits == 5 && blueHit {
            tier = .third
            perBetGross = 3_000.0
        } else if redHits == 5 || (redHits == 4 && blueHit) {
            tier = .fourth
            perBetGross = 200.0
        } else if redHits == 4 || (redHits == 3 && blueHit) {
            tier = .fifth
            perBetGross = 10.0
        } else if blueHit {
            tier = .sixth
            perBetGross = 5.0
        } else if specialActive && redHits == 3 && !blueHit {
            tier = .fortune
            perBetGross = 5.0
        } else {
            tier = .none
            perBetGross = 0.0
        }

        let grossTotal = perBetGross * Double(mult)
        // 2024 年四部门 12 号公告：单注/单期一次中奖收入 > 10,000 元按全额 20% 征收偶然所得税
        let tax = grossTotal > 10_000.0 ? grossTotal * 0.20 : 0.0
        let netTotal = grossTotal - tax

        return PrizeResult(
            drawIssue: draw.issue,
            tier: tier,
            redHits: redHits,
            blueHit: blueHit,
            multiplier: mult,
            grossPerBet: perBetGross,
            grossTotal: grossTotal,
            taxAmount: tax,
            netTotal: netTotal,
            isSpecialProvisionUsed: specialActive
        )
    }

    /// 汇总选号本与月度理性账本
    public static func computeLedger(
        tickets: [SavedTicket],
        budgetConfig: MonthlyBudgetConfig,
        referenceDate: Date = Date()
    ) -> LedgerSummary {
        let purchased = tickets.filter { !$0.isDeleted && $0.isPurchased }
        let cal = Calendar(identifier: .gregorian)
        let curComps = cal.dateComponents([.year, .month], from: referenceDate)

        var totalCost = 0.0
        var totalWon = 0.0
        var monthCost = 0.0
        var wins = 0
        var totalBets = 0

        for t in purchased {
            totalCost += t.betCost
            totalBets += t.multiplier
            if let prize = t.verifiedPrize, prize.tier != .none {
                totalWon += prize.netTotal
                wins += 1
            }
            let tComps = cal.dateComponents([.year, .month], from: t.createdAt)
            if tComps.year == curComps.year && tComps.month == curComps.month {
                monthCost += t.betCost
            }
        }

        let limit = max(20.0, budgetConfig.monthlyLimitYuan)
        return LedgerSummary(
            totalCost: totalCost,
            totalNetWon: totalWon,
            netProfit: totalWon - totalCost,
            currentMonthCost: monthCost,
            monthlyLimit: limit,
            budgetUtilization: monthCost / limit,
            winCount: wins,
            totalPurchasedBets: totalBets
        )
    }
}
