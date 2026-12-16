import Foundation

/// 倍投个税悬崖预警结果（针对 2024 四部门 12 号公告 >10,000 元全额 20% 偶得税）
public struct MultiplierTaxAdvice: Sendable, Equatable {
    public let multiplier: Int
    public let betCost: Double
    public let thirdPrizeGross: Double
    public let thirdPrizeNet: Double
    public let thirdPrizeTaxTriggered: Bool
    public let fourthPrizeTaxTriggered: Bool
    public let warningMessage: String?
}

/// 倍投个税悬崖评估器
public enum MultiplierTaxAdvisor {
    public static func evaluate(multiplier: Int) -> MultiplierTaxAdvice {
        let m = max(1, min(99, multiplier))
        let cost = Double(m) * 2.0
        let thirdGross = Double(m) * 3_000.0
        let thirdTax = thirdGross > 10_000.0
        let thirdNet = thirdTax ? thirdGross * 0.80 : thirdGross

        let fourthGross = Double(m) * 200.0
        let fourthTax = fourthGross > 10_000.0

        let warning: String?
        if fourthTax {
            warning = "个税双重悬崖预警：\(m) 倍连四等奖（\(Int(fourthGross))元）及三等奖（\(Int(thirdGross))元）均触发全额 20% 偶得税，建议拆分为 ≤3 倍多期分散。"
        } else if m == 4 {
            warning = "个税悬崖提醒：三等奖 3 倍可免税全拿 ¥9,000；4 倍税前 ¥12,000 触发全额 20% 税后仅剩 ¥9,600（多投 ¥2 仅多拿 ¥600），建议 ≤3 倍或 ≥5 倍。"
        } else if thirdTax {
            warning = "个税提醒：\(m) 倍三等奖税前 ¥\(Int(thirdGross)) 已超过万元免税线，中奖后将按全额扣缴 20% 偶得税（实得 ¥\(Int(thirdNet))）。"
        } else {
            warning = nil
        }

        return MultiplierTaxAdvice(
            multiplier: m,
            betCost: cost,
            thirdPrizeGross: thirdGross,
            thirdPrizeNet: thirdNet,
            thirdPrizeTaxTriggered: thirdTax,
            fourthPrizeTaxTriggered: fourthTax,
            warningMessage: warning
        )
    }
}

/// 分流派 / 分策略版本实盘归因桶
public struct BucketAttribution: Codable, Sendable, Equatable, Identifiable {
    public var id: String { label }
    public let label: String
    public let ticketCount: Int
    public let totalBets: Int
    public let totalCost: Double
    public let totalNetWon: Double
    public let verifiedCount: Int
    public let avgRedHits: Double
    public let blueHitRate: Double
    public let avgAntiCrowdingScore: Double
}

/// 个人实买选号偏误与反拥挤习惯诊断
public struct PersonalBiasReport: Codable, Sendable, Equatable {
    public let analyzedTicketCount: Int
    /// 实买红球中落在 01...31 生日区的比例（理论均匀基线 31/33 = 93.9%）
    public let birthdayBallRatio: Double
    /// 6 个红球全部 <= 31 的注单比例（理论均匀基线 C(31,6)/C(33,6) = 66.5%）
    public let allBirthdayTicketRatio: Double
    /// 反大众拥挤分 < 50 分的低效注单比例
    public let lowAntiCrowdingRatio: Double
    /// 曾与历史已开奖 6+0 完全撞号的注单数
    public let historicalExactMatches: Int
    /// 最常出现的尾数 Top 3
    public let topTailDigits: [Int]
    public let adviceList: [String]
}

/// 实盘购买概率研究与策略归因总报告
public struct PurchaseAnalyticsReport: Codable, Sendable, Equatable {
    public let totalPurchasedTickets: Int
    public let totalPurchasedBets: Int
    public let verifiedPurchasedTickets: Int
    public let totalCost: Double
    public let totalNetWon: Double
    public let netProfit: Double
    public let avgRedHits: Double
    public let expectedRedHits: Double
    public let redHitsZ: Double
    public let redHitsPValue: Double
    public let blueHitRate: Double
    public let expectedBlueHitRate: Double
    public let blueHitZ: Double
    public let blueHitPValue: Double
    public let avgAntiCrowdingScore: Double
    public let bySourceOrStyle: [BucketAttribution]
    public let byPolicyVersion: [BucketAttribution]
    public let personalBias: PersonalBiasReport
}

/// 实盘归因、超几何概率检验与 Mac 研究报告生成器
public enum PurchaseAnalytics {
    /// 理论单注红球命中期望：6 * 6 / 33 = 1.090909...
    public static let theoreticalRedHitMean: Double = 36.0 / 33.0
    /// 理论单注红球命中方差：Hypergeom(33, 6, 6) = 6 * (6/33) * (27/33) * (27/32)
    public static let theoreticalRedHitVariance: Double = 6.0 * (6.0 / 33.0) * (27.0 / 33.0) * (27.0 / 32.0)
    /// 理论单注蓝球命中率：1/16
    public static let theoreticalBlueHitMean: Double = 1.0 / 16.0
    /// 理论单注蓝球方差：(1/16) * (15/16)
    public static let theoreticalBlueHitVariance: Double = (1.0 / 16.0) * (15.0 / 16.0)

    public static func analyze(tickets: [SavedTicket], draws: [DrawRecord]) -> PurchaseAnalyticsReport {
        let purchased = tickets.filter { !$0.isDeleted && $0.isPurchased }
        guard !purchased.isEmpty else {
            return PurchaseAnalyticsReport(
                totalPurchasedTickets: 0,
                totalPurchasedBets: 0,
                verifiedPurchasedTickets: 0,
                totalCost: 0,
                totalNetWon: 0,
                netProfit: 0,
                avgRedHits: 0,
                expectedRedHits: theoreticalRedHitMean,
                redHitsZ: 0,
                redHitsPValue: 1.0,
                blueHitRate: 0,
                expectedBlueHitRate: theoreticalBlueHitMean,
                blueHitZ: 0,
                blueHitPValue: 1.0,
                avgAntiCrowdingScore: 0,
                bySourceOrStyle: [],
                byPolicyVersion: [],
                personalBias: PersonalBiasReport(
                    analyzedTicketCount: 0,
                    birthdayBallRatio: 0,
                    allBirthdayTicketRatio: 0,
                    lowAntiCrowdingRatio: 0,
                    historicalExactMatches: 0,
                    topTailDigits: [],
                    adviceList: ["暂无已实买记录，在「选号本」点「+ 录单」或将收藏切为「已实买」后自动开始实盘归因。"]
                )
            )
        }

        let drawMap = Dictionary(uniqueKeysWithValues: draws.map { ($0.issue, $0) })
        let sortedAsc = draws.filter(\.isValid).sorted { $0.issue < $1.issue }
        let prevMask = sortedAsc.last?.redMask ?? 0
        let histExactSet = Set(sortedAsc.map(\.redMask))

        struct EnrichedTicket {
            let ticket: SavedTicket
            let prize: PrizeResult?
            let antiCrowding: Double
            let sourceLabel: String
            let policyLabel: String
        }

        var enriched: [EnrichedTicket] = []
        enriched.reserveCapacity(purchased.count)

        var totalBets = 0
        var totalCost = 0.0
        var totalNetWon = 0.0
        var verifiedCount = 0
        var redHitSum = 0.0
        var blueHitSum = 0.0
        var acSum = 0.0

        var birthdayBallCount = 0
        var totalRedBalls = 0
        var allBirthdayTickets = 0
        var lowCrowdingTickets = 0
        var histMatchTickets = 0
        var tailCounts = [Int](repeating: 0, count: 10)

        for t in purchased {
            let prize: PrizeResult?
            if let v = t.verifiedPrize {
                prize = v
            } else if let draw = drawMap[t.targetIssue] {
                prize = PrizeEvaluator.evaluate(
                    ticketReds: t.reds,
                    ticketBlue: t.blue,
                    multiplier: t.multiplier,
                    against: draw
                )
            } else {
                prize = nil
            }

            let acScore: Double
            if let recorded = t.antiCrowdingScoreAtEntry {
                acScore = recorded
            } else {
                var mask: UInt64 = 0
                for r in t.reds where r >= 1 && r <= 33 {
                    mask |= (UInt64(1) << UInt64(r - 1))
                }
                acScore = AntiCrowdingEV.evaluate(
                    redsOneBased: t.reds,
                    redMask: mask,
                    blueOneBased: t.blue,
                    prevMask: prevMask,
                    histExactSet: histExactSet
                ).score
            }

            totalBets += t.multiplier
            totalCost += t.betCost
            acSum += acScore

            if let p = prize {
                verifiedCount += 1
                redHitSum += Double(p.redHits)
                blueHitSum += p.blueHit ? 1.0 : 0.0
                if p.tier != .none {
                    totalNetWon += p.netTotal
                }
            }

            // 个人偏误统计
            var mask: UInt64 = 0
            for r in t.reds where r >= 1 && r <= 33 {
                totalRedBalls += 1
                if r <= 31 { birthdayBallCount += 1 }
                tailCounts[Int(r % 10)] += 1
                mask |= (UInt64(1) << UInt64(r - 1))
            }
            if t.reds.allSatisfy({ $0 <= 31 }) {
                allBirthdayTickets += 1
            }
            if acScore < 50.0 {
                lowCrowdingTickets += 1
            }
            if histExactSet.contains(mask) {
                histMatchTickets += 1
            }

            let sLabel = t.style?.shortTitle ?? t.source.rawValue
            let pLabel = t.policyVersionTag ?? "未标版本"
            enriched.append(EnrichedTicket(
                ticket: t,
                prize: prize,
                antiCrowding: acScore,
                sourceLabel: sLabel,
                policyLabel: pLabel
            ))
        }

        let avgRedHits = verifiedCount > 0 ? redHitSum / Double(verifiedCount) : 0.0
        let blueHitRate = verifiedCount > 0 ? blueHitSum / Double(verifiedCount) : 0.0

        let redZ: Double
        let redP: Double
        let blueZ: Double
        let blueP: Double
        if verifiedCount >= 1 {
            let n = Double(verifiedCount)
            redZ = (avgRedHits - theoreticalRedHitMean) / sqrt(theoreticalRedHitVariance / n)
            redP = SpecialFunctions.normalTwoSidedPValue(z: redZ)
            blueZ = (blueHitRate - theoreticalBlueHitMean) / sqrt(theoreticalBlueHitVariance / n)
            blueP = SpecialFunctions.normalTwoSidedPValue(z: blueZ)
        } else {
            redZ = 0.0
            redP = 1.0
            blueZ = 0.0
            blueP = 1.0
        }

        func buildBuckets(_ keyPath: KeyPath<EnrichedTicket, String>) -> [BucketAttribution] {
            let grouped = Dictionary(grouping: enriched, by: { $0[keyPath: keyPath] })
            return grouped.map { label, items in
                var bTickets = 0
                var bBets = 0
                var bCost = 0.0
                var bWon = 0.0
                var bVerified = 0
                var bRedSum = 0.0
                var bBlueSum = 0.0
                var bACSum = 0.0

                for item in items {
                    bTickets += 1
                    bBets += item.ticket.multiplier
                    bCost += item.ticket.betCost
                    bACSum += item.antiCrowding
                    if let p = item.prize {
                        bVerified += 1
                        bRedSum += Double(p.redHits)
                        bBlueSum += p.blueHit ? 1.0 : 0.0
                        if p.tier != .none { bWon += p.netTotal }
                    }
                }
                return BucketAttribution(
                    label: label,
                    ticketCount: bTickets,
                    totalBets: bBets,
                    totalCost: bCost,
                    totalNetWon: bWon,
                    verifiedCount: bVerified,
                    avgRedHits: bVerified > 0 ? bRedSum / Double(bVerified) : 0.0,
                    blueHitRate: bVerified > 0 ? bBlueSum / Double(bVerified) : 0.0,
                    avgAntiCrowdingScore: bTickets > 0 ? bACSum / Double(bTickets) : 0.0
                )
            }.sorted { $0.ticketCount > $1.ticketCount }
        }

        let bBallRatio = totalRedBalls > 0 ? Double(birthdayBallCount) / Double(totalRedBalls) : 0.0
        let allBRatio = Double(allBirthdayTickets) / Double(purchased.count)
        let lowRatio = Double(lowCrowdingTickets) / Double(purchased.count)
        let topTails = (0...9).sorted { tailCounts[$0] > tailCounts[$1] }.prefix(3).filter { tailCounts[$0] > 0 }

        var advice: [String] = []
        if allBRatio > 0.78 {
            advice.append(String(format: "生日区扎堆：%.0f%% 的实买注单全部落在 01~31（随机基线 66.5%%），建议每注至少放 1~2 枚 32/33 高区号避开平分人群。", allBRatio * 100.0))
        }
        if lowRatio > 0.30 {
            advice.append(String(format: "反拥挤待优化：有 %.0f%% 的注单反拥挤分低于 50，建议买前在「体检」页筛到 ≥70 分。", lowRatio * 100.0))
        }
        if histMatchTickets > 0 {
            advice.append("历史撞号提示：发现 \(histMatchTickets) 注实买组合曾与历史已开出红球完全一致，此类高频复买号易被多人撞号。")
        }
        if verifiedCount > 0 && verifiedCount < 30 {
            advice.append("当前已开奖实买仅 \(verifiedCount) 注，统计功效有限（建议 ≥30 注后再看实盘均命中归因，核心选号仍以全量 3,540 期 4 门限为准）。")
        }
        if advice.isEmpty {
            advice.append(String(format: "实买结构健康：平均反拥挤分 %.1f，生日扎堆比例控制在 %.0f%%，继续保持理性预算纪律。", acSum / Double(purchased.count), allBRatio * 100.0))
        }

        return PurchaseAnalyticsReport(
            totalPurchasedTickets: purchased.count,
            totalPurchasedBets: totalBets,
            verifiedPurchasedTickets: verifiedCount,
            totalCost: totalCost,
            totalNetWon: totalNetWon,
            netProfit: totalNetWon - totalCost,
            avgRedHits: avgRedHits,
            expectedRedHits: theoreticalRedHitMean,
            redHitsZ: redZ,
            redHitsPValue: redP,
            blueHitRate: blueHitRate,
            expectedBlueHitRate: theoreticalBlueHitMean,
            blueHitZ: blueZ,
            blueHitPValue: blueP,
            avgAntiCrowdingScore: acSum / Double(purchased.count),
            bySourceOrStyle: buildBuckets(\.sourceLabel),
            byPolicyVersion: buildBuckets(\.policyLabel),
            personalBias: PersonalBiasReport(
                analyzedTicketCount: purchased.count,
                birthdayBallRatio: bBallRatio,
                allBirthdayTicketRatio: allBRatio,
                lowAntiCrowdingRatio: lowRatio,
                historicalExactMatches: histMatchTickets,
                topTailDigits: Array(topTails),
                adviceList: advice
            )
        )
    }

    /// 生成供 Mac 电脑端归档留存的实盘研究与策略升级 Markdown 报告
    public static func renderMarkdownReport(vault: VaultSnapshot, draws: [DrawRecord]) -> String {
        let analytics = analyze(tickets: vault.tickets, draws: draws)
        let activePolicy = vault.policies.first(where: { $0.id == vault.activePolicyID }) ?? vault.policies.last ?? .initial
        let wf = WalkForwardBacktest.run(history: draws, currentPolicy: activePolicy, evaluationWindow: 500)

        let fmt = ISO8601DateFormatter()
        var lines: [String] = []
        lines.append("# SSQQuant 实盘研究与策略演进报告")
        lines.append("")
        lines.append("- 生成时间：`\(fmt.string(from: Date()))`")
        lines.append("- 保险库最新端：`\(vault.deviceName)`（更新时间 `\(fmt.string(from: vault.updatedAt))`）")
        lines.append("- 全量开奖底座：**\(draws.count) 期**（最新期号：`\(draws.first?.issue ?? "-")`）")
        lines.append("- 当前活跃策略：**\(activePolicy.versionTag)**（月度理性预算：`¥\(Int(vault.budgetConfig.monthlyLimitYuan))`）")
        lines.append("")
        lines.append("## 1. 实盘购买与理论概率对照")
        lines.append("")
        lines.append("| 指标 | 实盘数据 | 理论基准 | 统计显著性 |")
        lines.append("| :--- | :--- | :--- | :--- |")
        lines.append("| 实买注单 / 总注数 | \(analytics.totalPurchasedTickets) 单 / \(analytics.totalPurchasedBets) 注 | - | 已验奖 \(analytics.verifiedPurchasedTickets) 单 |")
        lines.append(String(format: "| 累计投入 / 税后中奖 / 净盈亏 | ¥%.2f / ¥%.2f / %@¥%.2f | - | 平均反拥挤 %.1f 分 |",
                            analytics.totalCost, analytics.totalNetWon, analytics.netProfit >= 0 ? "+" : "-", abs(analytics.netProfit), analytics.avgAntiCrowdingScore))
        lines.append(String(format: "| 平均红球命中 | %.3f 颗 | %.3f 颗 | Z=%+.2f (p=%.3f) |",
                            analytics.avgRedHits, analytics.expectedRedHits, analytics.redHitsZ, analytics.redHitsPValue))
        lines.append(String(format: "| 蓝球命中率 | %.2f%% | %.2f%% | Z=%+.2f (p=%.3f) |",
                            analytics.blueHitRate * 100.0, analytics.expectedBlueHitRate * 100.0, analytics.blueHitZ, analytics.blueHitPValue))
        lines.append("")
        lines.append("## 2. 分流派与分策略版本归因")
        lines.append("")
        lines.append("| 来源 / 流派 | 单数(注数) | 已验奖均红命中 | 蓝命中率 | 均反拥挤分 | 税后净盈亏 |")
        lines.append("| :--- | :--- | :--- | :--- | :--- | :--- |")
        for b in analytics.bySourceOrStyle {
            let net = b.totalNetWon - b.totalCost
            lines.append(String(format: "| %@ | %d (%d注) | %.2f | %.1f%% | %.1f | %@¥%.2f |",
                                b.label, b.ticketCount, b.totalBets, b.avgRedHits, b.blueHitRate * 100.0, b.avgAntiCrowdingScore, net >= 0 ? "+" : "-", abs(net)))
        }
        lines.append("")
        lines.append("## 3. 个人选号偏误体检")
        lines.append("")
        for tip in analytics.personalBias.adviceList {
            lines.append("- \(tip)")
        }
        lines.append("")
        lines.append("## 4. 全量 500 期 Walk-Forward 升级评估")
        lines.append("")
        lines.append("- 是否建议升级：**\(wf.gateEvaluation.shouldRecommendUpgrade ? "YES（4门限全绿）" : "NO（维持保守）")**")
        lines.append("- 审计结论：\(wf.gateEvaluation.summary)")
        lines.append("")
        lines.append("## 5. 策略升级演进日志（最近 10 条）")
        lines.append("")
        if vault.journal.isEmpty {
            lines.append("- 暂无演进记录")
        } else {
            for j in vault.journal.prefix(10) {
                lines.append("- `\(fmt.string(from: j.createdAt))` [\(j.action.rawValue)] `\(j.fromVersion)` → `\(j.toVersion)`（\(j.deviceName)）：\(j.summary)")
            }
        }
        lines.append("")
        if !vault.snapshots.isEmpty {
            let dev = DeviationEngine.analyze(
                snapshots: vault.snapshots,
                tickets: vault.tickets,
                draws: draws,
                tunerState: vault.tunerState,
                budgetConfig: vault.budgetConfig
            )
            lines.append("## 6. 偏差分析与序贯门控摘要")
            lines.append("")
            lines.append("- 自动闭环状态：**\(vault.tunerState.regimeState.rawValue)**（版本 `\(vault.tunerState.versionTag)`，已结算 \(dev.settledIssues) 期快照）")
            for tip in dev.honestSummary {
                lines.append("- \(tip)")
            }
            lines.append("")
        }
        return lines.joined(separator: "\n")
    }
}
