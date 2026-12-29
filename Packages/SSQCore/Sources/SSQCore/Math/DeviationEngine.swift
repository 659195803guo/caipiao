import Foundation

public enum DeviationCohort: String, Codable, Sendable, Hashable, CaseIterable, Identifiable {
    case unifiedOptimal = "unifiedOptimal"
    case shadowBest = "shadowBest"
    case compositeOptimal = "compositeOptimal"
    case classicCold = "classicCold"
    case balancedShape = "balancedShape"
    case antiCrowdingEV = "antiCrowdingEV"
    case allRecommended = "allRecommended"
    case purchased = "purchased"
    case unpicked = "unpicked"
    case randomControl = "randomControl"

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .unifiedOptimal: return "全局最优解"
        case .shadowBest: return "影子挑战者"
        case .compositeOptimal: return "综合最优(旧)"
        case .classicCold: return "极冷回补(旧)"
        case .balancedShape: return "形态均衡(旧)"
        case .antiCrowdingEV: return "高 EV(旧)"
        case .allRecommended: return "全部推荐"
        case .purchased: return "实买注单"
        case .unpicked: return "未选中推荐"
        case .randomControl: return "机选对照"
        }
    }
}

public enum MacroMetricKind: String, Codable, Sendable, CaseIterable, Identifiable {
    case sum, span, odd, big, zoneDispersion, ac, consecPairs, sameTailExcess, repeatCount, primeLottery

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .sum: return "和值"
        case .span: return "跨度"
        case .odd: return "奇数个数"
        case .big: return "大数个数"
        case .zoneDispersion: return "三区离散度"
        case .ac: return "AC 值"
        case .consecPairs: return "连号对数"
        case .sameTailExcess: return "同尾冗余"
        case .repeatCount: return "上期重号"
        case .primeLottery: return "彩票质数"
        }
    }
}

/// 维度一：命中偏差与状态对齐标准化中奖比 (SMR)
public struct HitDeviation: Codable, Sendable, Equatable, Identifiable {
    public var id: String { cohort.rawValue }
    public let cohort: DeviationCohort
    public let ticketCount: Int
    public let settledIssues: Int
    public let effectiveSampleSizeRed: Double
    public let avgDEFFRed: Double
    public let redHitHistogram: [Int]
    public let meanRedHits: Double
    public let expectedRedHits: Double
    public let redDeviationRate: Double
    public let redCI95Lower: Double
    public let redCI95Upper: Double
    public let blueHitRate: Double
    public let expectedBlueHitRate: Double
    public let blueCI95Lower: Double
    public let blueCI95Upper: Double
    public let anyPrizeRate: Double
    public let expectedAnyPrizeRate: Double
    public let anyPrizeSMR: Double
    public let anyPrizeCI95Lower: Double
    public let anyPrizeCI95Upper: Double
    public let tierCounts: [String: Int]
    public let tierExpected: [String: Double]
    public let gofChiSquareP: Double
    public let lowDiversityWarning: Bool
}

/// 维度二：概率校准偏差（条件伯努利 DP SLL / 33 维 Brier / DP-PIT / Czado PIT / 秩均值 / 自适应 ECE）
public struct CalibrationDeviation: Codable, Sendable, Equatable {
    public let settledIssues: Int
    public let redSubsetLogLoss: Double
    public let uniformRedSubsetLogLoss: Double
    public let redSLLSkillBits: Double
    public let redLLSS: Double
    public let redBrier: Double
    public let uniformRedBrier: Double
    public let redBSS: Double
    public let blueLogLoss: Double
    public let uniformBlueLogLoss: Double
    public let blueLLSS: Double
    public let blueBrier: Double
    public let uniformBlueBrier: Double
    public let blueBSS: Double
    public let redPITHistogram: [Double]
    public let redPITUniformityP: Double
    public let czadoHitPITHistogram: [Double]
    public let redRankMean: Double
    public let redRankZ: Double
    public let redRankPValue: Double
    public let redAdaptiveECE: Double
    public let blueAdaptiveECE: Double
    public let cumulativeRedSkillBitsSeries: [Double]
}

/// 维度三：10 项宏观结构偏差（均值偏移、方差压缩比、动态追踪）
public struct StructureDeviation: Codable, Sendable, Equatable, Identifiable {
    public var id: String { metric.rawValue }
    public let metric: MacroMetricKind
    public let label: String
    public let meanRecommended: Double
    public let meanDrawn: Double
    public let theoreticalMean: Double
    public let theoreticalStdDev: Double
    public let meanDiff: Double
    public let tScore: Double
    public let pValue: Double
    public let varianceCompressionRatio: Double
    public let trackingCorrelation: Double
    public let trackingPValue: Double
    public let bhAdjustedPValue: Double
    public let isOverCenteredAlert: Bool
}

/// 维度四：策略对照与序贯 e-BH 证据
public struct CohortComparison: Codable, Sendable, Equatable, Identifiable {
    public var id: String { "\(cohortA.rawValue)_vs_\(cohortB.rawValue)" }
    public let cohortA: DeviationCohort
    public let cohortB: DeviationCohort
    public let settledIssues: Int
    public let pairedMeanDiffRed: Double
    public let permutationPValue: Double
    public let holmRejected: Bool
    public let eValueUp: Double
    public let eValueDown: Double
    public let eBHRejected: Bool
    public let prplEBLower: Double
    public let prplEBUpper: Double
    public let evidenceLabel: String
}

/// 维度五：经济回报偏差（可检验固定奖 ROI vs 账面现金流 vs 模型反拥挤估算）
public struct EconomicDeviation: Codable, Sendable, Equatable {
    public let totalPurchasedTickets: Int
    public let totalPurchasedBets: Int
    public let totalCost: Double
    public let totalNetWon: Double
    public let netCashFlow: Double
    public let realizedFixedPrizeWon: Double
    public let expectedFixedPrizeWon: Double
    public let fixedPrizeROIDeviation: Double
    public let fixedPrizeROICI95Lower: Double
    public let fixedPrizeROICI95Upper: Double
    public let realizedNetReturnRate: Double
    public let modeledAntiCrowdingEVGainYuan: Double
    public let currentMonthCost: Double
    public let monthlyLimit: Double
    public let budgetUtilization: Double
    public let multiplierTaxEvents: Int
    public let consecutiveLossStreak: Int
    public let lossChasingAlert: Bool
}

/// 统计功效与所需样本量进度
public struct PowerStatus: Codable, Sendable, Equatable {
    public let settledIssues: Int
    public let effectiveRedSamples: Double
    public let avgDEFFRed: Double
    public let requiredDrawsFor5PctRedLift: Int
    public let requiredYearsFor5PctRedLift: Double
    public let requiredDrawsFor10PctRedLift: Int
    public let requiredYearsFor10PctRedLift: Double
    public let progressTo10PctLift: Double
}

public struct DeviationReport: Codable, Sendable, Equatable {
    public let generatedAt: Date
    public let settledIssues: Int
    public let hits: [HitDeviation]
    public let calibration: CalibrationDeviation
    public let structure: [StructureDeviation]
    public let comparisons: [CohortComparison]
    public let economics: EconomicDeviation
    public let power: PowerStatus
    public let honestSummary: [String]
}

/// 五维购彩偏差分析引擎（按期聚类稳健推断 + 2026 双状态对齐 + 条件伯努利 DP-PIT + 序贯证据）
public enum DeviationEngine {
    public static let expectedRedHits: Double = 12.0 / 11.0
    public static let varianceRedHits: Double = 729.0 / 968.0
    public static let expectedBlueHit: Double = 1.0 / 16.0
    public static let uniformSubsetLogLoss: Double = SpecialFunctions.logComb(n: 33, k: 6) // 13.917677...
    public static let uniformRedBrier: Double = 54.0 / 11.0
    public static let uniformBlueLogLoss: Double = log(16.0)
    public static let uniformBlueBrier: Double = 15.0 / 16.0

    public static func analyze(
        snapshots: [RecommendationSnapshot],
        tickets: [SavedTicket],
        draws: [DrawRecord],
        tunerState: AutoTunerState = .initial,
        budgetConfig: MonthlyBudgetConfig = MonthlyBudgetConfig()
    ) -> DeviationReport {
        let validDraws = draws.filter(\.isValid)
        let drawMap = Dictionary(uniqueKeysWithValues: validDraws.map { ($0.issue, $0) })
        let sortedDrawsAsc = validDraws.sorted { $0.issue < $1.issue }
        var prevDrawMap: [String: UInt64] = [:]
        for i in 1..<sortedDrawsAsc.count {
            prevDrawMap[sortedDrawsAsc[i].issue] = sortedDrawsAsc[i - 1].redMask
        }

        let settledSnaps = snapshots
            .filter { drawMap[$0.targetIssue] != nil }
            .sorted { $0.targetIssue < $1.targetIssue }

        let activePurchased = tickets.filter { !$0.isDeleted && $0.isPurchased }
        let purchasedByIssue = Dictionary(grouping: activePurchased, by: \.targetIssue)

        // 构建各期已结算票据组
        func extractCohortTickets(cohort: DeviationCohort, snap: RecommendationSnapshot) -> [SettledArmTicket] {
            let pSet = Set(snap.purchasedTicketIDs)
            switch cohort {
            case .unifiedOptimal:
                guard let opt = snap.optimalTicket else { return [] }
                return [SettledArmTicket(reds: opt.reds, redMask: opt.redMask, blue: opt.blue, multiplier: 1, antiCrowdingScore: opt.antiCrowdingScore, modeledEV: opt.modeledPostTaxEV, snapshotTicket: opt)]
            case .shadowBest:
                return snap.shadowTickets.map {
                    SettledArmTicket(reds: $0.reds, redMask: $0.redMask, blue: $0.blue, multiplier: 1, antiCrowdingScore: $0.antiCrowdingScore, modeledEV: $0.modeledPostTaxEV, snapshotTicket: $0)
                }
            case .compositeOptimal:
                return snap.styleTickets.filter { $0.style == .compositeOptimal }.map {
                    SettledArmTicket(reds: $0.reds, redMask: $0.redMask, blue: $0.blue, multiplier: 1, antiCrowdingScore: $0.antiCrowdingScore, modeledEV: $0.modeledPostTaxEV, snapshotTicket: $0)
                }
            case .classicCold:
                return snap.styleTickets.filter { $0.style == .classicCold }.map {
                    SettledArmTicket(reds: $0.reds, redMask: $0.redMask, blue: $0.blue, multiplier: 1, antiCrowdingScore: $0.antiCrowdingScore, modeledEV: $0.modeledPostTaxEV, snapshotTicket: $0)
                }
            case .balancedShape:
                return snap.styleTickets.filter { $0.style == .balancedShape }.map {
                    SettledArmTicket(reds: $0.reds, redMask: $0.redMask, blue: $0.blue, multiplier: 1, antiCrowdingScore: $0.antiCrowdingScore, modeledEV: $0.modeledPostTaxEV, snapshotTicket: $0)
                }
            case .antiCrowdingEV:
                return snap.styleTickets.filter { $0.style == .antiCrowdingEV }.map {
                    SettledArmTicket(reds: $0.reds, redMask: $0.redMask, blue: $0.blue, multiplier: 1, antiCrowdingScore: $0.antiCrowdingScore, modeledEV: $0.modeledPostTaxEV, snapshotTicket: $0)
                }
            case .allRecommended:
                return snap.styleTickets.map {
                    SettledArmTicket(reds: $0.reds, redMask: $0.redMask, blue: $0.blue, multiplier: 1, antiCrowdingScore: $0.antiCrowdingScore, modeledEV: $0.modeledPostTaxEV, snapshotTicket: $0)
                }
            case .unpicked:
                return snap.styleTickets.filter { !pSet.contains($0.id) }.map {
                    SettledArmTicket(reds: $0.reds, redMask: $0.redMask, blue: $0.blue, multiplier: 1, antiCrowdingScore: $0.antiCrowdingScore, modeledEV: $0.modeledPostTaxEV, snapshotTicket: $0)
                }
            case .randomControl:
                return snap.controlTickets.map {
                    SettledArmTicket(reds: $0.reds, redMask: $0.redMask, blue: $0.blue, multiplier: 1, antiCrowdingScore: $0.antiCrowdingScore, modeledEV: $0.modeledPostTaxEV, snapshotTicket: $0)
                }
            case .purchased:
                if let saved = purchasedByIssue[snap.targetIssue], !saved.isEmpty {
                    return saved.map { st in
                        var m: UInt64 = 0
                        for r in st.reds where r >= 1 && r <= 33 { m |= (UInt64(1) << UInt64(r - 1)) }
                        let ac = st.antiCrowdingScoreAtEntry ?? 50.0
                        let ev = AntiCrowdingEV.simulateAfterTaxEV(
                            antiCrowdingScore: ac,
                            poolAmountYuan: snap.poolAmountAtCapture ?? 1_200_000_000.0,
                            isSpecialProvisionActive: snap.isSpecialProvisionActive
                        ).totalAfterTaxEV
                        return SettledArmTicket(reds: st.reds, redMask: m, blue: st.blue, multiplier: st.multiplier, antiCrowdingScore: ac, modeledEV: ev, snapshotTicket: nil)
                    }
                }
                return snap.styleTickets.filter { pSet.contains($0.id) }.map {
                    SettledArmTicket(reds: $0.reds, redMask: $0.redMask, blue: $0.blue, multiplier: 1, antiCrowdingScore: $0.antiCrowdingScore, modeledEV: $0.modeledPostTaxEV, snapshotTicket: $0)
                }
            }
        }

        // 维度 1：各组命中偏差
        var hitDeviations: [HitDeviation] = []
        var avgDEFFAllRec = 1.0
        var totalESSAllRec = 0.0

        for cohort in DeviationCohort.allCases {
            var issueRedMeans: [Double] = []
            var issueBlueMeans: [Double] = []
            var issueWinMeans: [Double] = []
            var issueExpectedWinProbs: [Double] = []
            var issueDEFFReds: [Double] = []
            var issueESSReds: [Double] = []
            var issueTicketCounts: [Int] = []

            var hist = [Int](repeating: 0, count: 7)
            var tierCounts = Dictionary(uniqueKeysWithValues: PrizeTier.allCases.map { ($0.rawValue, 0) })
            var tierExpected = Dictionary(uniqueKeysWithValues: PrizeTier.allCases.map { ($0.rawValue, 0.0) })
            var totalTickets = 0
            var totalBlueHits = 0
            var totalWins = 0
            var totalLowDiv = 0

            for snap in settledSnaps {
                guard let draw = drawMap[snap.targetIssue] else { continue }
                let items = extractCohortTickets(cohort: cohort, snap: snap)
                guard !items.isEmpty else { continue }

                let fuyun = draw.isSpecialProvisionActive && draw.issue >= DrawRecord.specialProvisionCutoffIssue
                let pWin0 = fuyun ? (2_066_488.0 / 17_721_088.0) : (1_188_988.0 / 17_721_088.0)

                var rSum = 0.0
                var bSum = 0.0
                var wSum = 0.0
                for item in items {
                    let eval = PrizeEvaluator.evaluate(
                        ticketReds: item.reds,
                        ticketBlue: item.blue,
                        multiplier: 1,
                        against: draw
                    )
                    let rh = eval.redHits
                    hist[max(0, min(6, rh))] += 1
                    rSum += Double(rh)
                    if eval.blueHit {
                        bSum += 1.0
                        totalBlueHits += 1
                    }
                    if eval.tier != .none {
                        wSum += 1.0
                        totalWins += 1
                    }
                    tierCounts[eval.tier.rawValue, default: 0] += 1
                    totalTickets += 1
                }

                // 累加状态对齐的奖级期望计数
                let m = Double(items.count)
                tierExpected[PrizeTier.first.rawValue, default: 0] += m * (1.0 / 17_721_088.0)
                tierExpected[PrizeTier.second.rawValue, default: 0] += m * (15.0 / 17_721_088.0)
                tierExpected[PrizeTier.third.rawValue, default: 0] += m * (162.0 / 17_721_088.0)
                tierExpected[PrizeTier.fourth.rawValue, default: 0] += m * (7_695.0 / 17_721_088.0)
                tierExpected[PrizeTier.fifth.rawValue, default: 0] += m * (137_475.0 / 17_721_088.0)
                tierExpected[PrizeTier.sixth.rawValue, default: 0] += m * (1_043_640.0 / 17_721_088.0)
                if fuyun {
                    tierExpected[PrizeTier.fortune.rawValue, default: 0] += m * (877_500.0 / 17_721_088.0)
                }

                let snapTix = items.compactMap(\.snapshotTicket)
                let deffSummary: DrawDEFFSummary
                if snapTix.count == items.count {
                    deffSummary = RecommendationSnapshot.computeDEFF(tickets: snapTix, isSpecialProvisionActive: fuyun)
                } else {
                    let tempTix = items.enumerated().map { idx, it in
                        SnapshotTicket(group: .style, rank: idx + 1, reds: it.reds, blue: it.blue, antiCrowdingScore: it.antiCrowdingScore, structureScore: 0, modeledPostTaxEV: it.modeledEV)
                    }
                    deffSummary = RecommendationSnapshot.computeDEFF(tickets: tempTix, isSpecialProvisionActive: fuyun)
                }

                if cohort == .allRecommended && (deffSummary.essRed < 2.5 || (!fuyun && deffSummary.essWin < 4.0)) {
                    totalLowDiv += 1
                }

                issueRedMeans.append(rSum / m)
                issueBlueMeans.append(bSum / m)
                issueWinMeans.append(wSum / m)
                issueExpectedWinProbs.append(pWin0)
                issueDEFFReds.append(deffSummary.deffRed)
                issueESSReds.append(deffSummary.essRed)
                issueTicketCounts.append(items.count)
            }

            let tCount = issueRedMeans.count
            let meanRed = tCount > 0 ? issueRedMeans.reduce(0.0, +) / Double(tCount) : 0.0
            let meanBlue = tCount > 0 ? issueBlueMeans.reduce(0.0, +) / Double(tCount) : 0.0
            let meanWin = tCount > 0 ? issueWinMeans.reduce(0.0, +) / Double(tCount) : 0.0
            let expWin = tCount > 0 ? issueExpectedWinProbs.reduce(0.0, +) / Double(tCount) : (1_188_988.0 / 17_721_088.0)
            let avgDEFF = tCount > 0 ? issueDEFFReds.reduce(0.0, +) / Double(tCount) : 1.0
            let totalESS = issueESSReds.reduce(0.0, +)

            if cohort == .allRecommended {
                avgDEFFAllRec = avgDEFF
                totalESSAllRec = totalESS
            }

            let redCI: (Double, Double)
            if tCount >= 30 {
                redCI = SequentialEvidence.clusterBootstrapBCa(values: issueRedMeans, B: 1000, seed: 101)
            } else if tCount > 0 {
                var varSum = 0.0
                for i in 0..<tCount {
                    varSum += varianceRedHits * issueDEFFReds[i] / Double(max(1, issueTicketCounts[i]))
                }
                let se0 = sqrt(varSum) / Double(tCount)
                redCI = (max(0.0, meanRed - 1.96 * se0), min(6.0, meanRed + 1.96 * se0))
            } else {
                redCI = (0.0, 0.0)
            }

            let isSingleTicketStream = tCount > 0 && issueTicketCounts.allSatisfy { $0 == 1 }
            let blueCI: (Double, Double)
            let winCI: (Double, Double)
            if tCount == 0 {
                blueCI = (0.0, 1.0)
                winCI = (0.0, 1.0)
            } else if isSingleTicketStream {
                blueCI = totalBlueHits <= 5
                    ? SpecialFunctions.clopperPearsonInterval(successes: totalBlueHits, trials: totalTickets)
                    : SpecialFunctions.wilsonInterval(successes: totalBlueHits, trials: totalTickets)
                winCI = totalWins <= 5
                    ? SpecialFunctions.clopperPearsonInterval(successes: totalWins, trials: totalTickets)
                    : SpecialFunctions.wilsonInterval(successes: totalWins, trials: totalTickets)
            } else if tCount >= 30 {
                blueCI = SequentialEvidence.clusterBootstrapBCa(values: issueBlueMeans, B: 1000, seed: 202)
                winCI = SequentialEvidence.clusterBootstrapBCa(values: issueWinMeans, B: 1000, seed: 303)
            } else {
                let bMean = meanBlue
                let bSe = sqrt(max(1e-9, expectedBlueHit * (1.0 - expectedBlueHit)) / Double(max(1, totalTickets)))
                blueCI = (max(0.0, bMean - 1.96 * bSe), min(1.0, bMean + 1.96 * bSe))
                let wSe = sqrt(max(1e-9, expWin * (1.0 - expWin)) / Double(max(1, tCount)))
                winCI = (max(0.0, meanWin - 1.96 * wSe), min(1.0, meanWin + 1.96 * wSe))
            }

            // 命中分布拟合优度（合并 3+ 颗保证期望频数）
            let gofP: Double
            if totalTickets >= 10 {
                let obsBins: [Double] = [
                    Double(hist[0]),
                    Double(hist[1]),
                    Double(hist[2]),
                    Double(hist[3] + hist[4] + hist[5] + hist[6])
                ]
                let p0 = SpecialFunctions.hypergeometricPMF(k: 0)
                let p1 = SpecialFunctions.hypergeometricPMF(k: 1)
                let p2 = SpecialFunctions.hypergeometricPMF(k: 2)
                let p3Plus = max(1e-9, 1.0 - (p0 + p1 + p2))
                let expBins = [p0, p1, p2, p3Plus].map { $0 * Double(totalTickets) }
                gofP = SpecialFunctions.chiSquareGOFPValue(observed: obsBins, expected: expBins)
            } else {
                gofP = 1.0
            }

            let expectedWinsTotal = (0..<tCount).reduce(0.0) { $0 + Double(issueTicketCounts[$1]) * issueExpectedWinProbs[$1] }
            let smr = expectedWinsTotal > 0 ? Double(totalWins) / expectedWinsTotal : 1.0

            hitDeviations.append(HitDeviation(
                cohort: cohort,
                ticketCount: totalTickets,
                settledIssues: tCount,
                effectiveSampleSizeRed: totalESS,
                avgDEFFRed: avgDEFF,
                redHitHistogram: hist,
                meanRedHits: meanRed,
                expectedRedHits: expectedRedHits,
                redDeviationRate: tCount > 0 ? (meanRed - expectedRedHits) / expectedRedHits : 0.0,
                redCI95Lower: redCI.0,
                redCI95Upper: redCI.1,
                blueHitRate: meanBlue,
                expectedBlueHitRate: expectedBlueHit,
                blueCI95Lower: blueCI.0,
                blueCI95Upper: blueCI.1,
                anyPrizeRate: meanWin,
                expectedAnyPrizeRate: expWin,
                anyPrizeSMR: smr,
                anyPrizeCI95Lower: winCI.0,
                anyPrizeCI95Upper: winCI.1,
                tierCounts: tierCounts,
                tierExpected: tierExpected,
                gofChiSquareP: gofP,
                lowDiversityWarning: totalLowDiv > 0
            ))
        }

        // 维度 2：概率校准偏差（条件伯努利 DP SLL / 33 维 Brier / DP-PIT / Czado PIT / 秩检验 / 自适应 ECE）
        let calibration = computeCalibration(settledSnaps: settledSnaps, drawMap: drawMap)

        // 维度 3：10 项宏观结构偏差
        let structure = computeStructureDeviations(
            settledSnaps: settledSnaps,
            drawMap: drawMap,
            prevDrawMap: prevDrawMap
        )

        // 维度 4：策略对照（4 流派 vs 随机对照 + 全部推荐 vs 对照 + 实买 vs 未选中）
        let comparisons = computeCohortComparisons(
            settledSnaps: settledSnaps,
            drawMap: drawMap,
            tunerState: tunerState,
            extractTickets: extractCohortTickets
        )

        // 维度 5：经济回报与预算纪律
        let economics = computeEconomics(
            purchasedTickets: activePurchased,
            draws: validDraws,
            drawMap: drawMap,
            budgetConfig: budgetConfig
        )

        // 统计功效与样本量进度（按聚类 DEFF 与 2.05x 序贯倍率换算）
        let power = computePowerStatus(
            settledIssues: settledSnaps.count,
            effectiveRedSamples: totalESSAllRec,
            avgDEFFRed: avgDEFFAllRec
        )

        let summary = buildHonestSummary(
            settledIssues: settledSnaps.count,
            hits: hitDeviations,
            calibration: calibration,
            comparisons: comparisons,
            economics: economics,
            tunerState: tunerState,
            power: power
        )

        return DeviationReport(
            generatedAt: Date(),
            settledIssues: settledSnaps.count,
            hits: hitDeviations,
            calibration: calibration,
            structure: structure,
            comparisons: comparisons,
            economics: economics,
            power: power,
            honestSummary: summary
        )
    }

    // MARK: - 维度 2：条件伯努利 DP-SLL / PIT / Czado PIT / 秩均值 / 自适应 ECE

    private static func computeCalibration(
        settledSnaps: [RecommendationSnapshot],
        drawMap: [String: DrawRecord]
    ) -> CalibrationDeviation {
        let valid = settledSnaps.filter {
            drawMap[$0.targetIssue] != nil && $0.redProbs.count == 33 && $0.blueProbs.count == 16
        }
        guard !valid.isEmpty else {
            return CalibrationDeviation(
                settledIssues: 0,
                redSubsetLogLoss: uniformSubsetLogLoss,
                uniformRedSubsetLogLoss: uniformSubsetLogLoss,
                redSLLSkillBits: 0,
                redLLSS: 0,
                redBrier: uniformRedBrier,
                uniformRedBrier: uniformRedBrier,
                redBSS: 0,
                blueLogLoss: uniformBlueLogLoss,
                uniformBlueLogLoss: uniformBlueLogLoss,
                blueLLSS: 0,
                blueBrier: uniformBlueBrier,
                uniformBlueBrier: uniformBlueBrier,
                blueBSS: 0,
                redPITHistogram: [Double](repeating: 0.1, count: 10),
                redPITUniformityP: 1.0,
                czadoHitPITHistogram: [Double](repeating: 0.1, count: 10),
                redRankMean: 17.0,
                redRankZ: 0.0,
                redRankPValue: 1.0,
                redAdaptiveECE: 0.0,
                blueAdaptiveECE: 0.0,
                cumulativeRedSkillBitsSeries: []
            )
        }

        var sumSLL = 0.0
        var sumRedBrier = 0.0
        var sumBlueLL = 0.0
        var sumBlueBrier = 0.0
        var pitBins = [Double](repeating: 0.0, count: 10)
        var totalPITCount = 0.0
        var rankMeans: [Double] = []
        var redProbOutcomePairs: [(p: Double, y: Double)] = []
        var blueProbOutcomePairs: [(p: Double, y: Double)] = []
        var cumSkillSeries: [Double] = []

        // Czado 离散非随机化 PIT（单注红球命中数 Hypergeom CDF）
        let hyperPMF = (0...6).map { SpecialFunctions.hypergeometricPMF(k: $0) }
        var hyperCDF = [Double](repeating: 0.0, count: 7)
        var cAcc = 0.0
        for k in 0...6 {
            cAcc += hyperPMF[k]
            hyperCDF[k] = min(1.0, cAcc)
        }
        var czadoHitSamples: [Int] = []

        for snap in valid {
            guard let draw = drawMap[snap.targetIssue] else { continue }
            let drawnSet = Set(draw.reds.map { Int($0 - 1) })

            // 1. 精确条件伯努利 DP SLL 与随机球序 DP-PIT
            let (sll, pits) = conditionalBernoulliDP(
                redProbs: snap.redProbs,
                drawnZeroBased: drawnSet,
                issue: snap.targetIssue
            )
            sumSLL += sll
            for u in pits {
                let bin = max(0, min(9, Int(u * 10.0)))
                pitBins[bin] += 1.0
                totalPITCount += 1.0
            }

            let countSoFar = Double(cumSkillSeries.count + 1)
            let meanSLLSoFar = sumSLL / countSoFar
            cumSkillSeries.append((uniformSubsetLogLoss - meanSLLSoFar) / log(2.0))

            // 2. 33 维 Brier & 蓝球 LL / Brier & 自适应 ECE 对
            let bsR = SelfOptimizer.redMultiLabelBrier(probs: snap.redProbs, actualRedsOneBased: draw.reds) * 33.0
            sumRedBrier += bsR
            for i in 0..<33 {
                let pMarg = max(1e-6, min(1.0 - 1e-6, 6.0 * snap.redProbs[i]))
                redProbOutcomePairs.append((pMarg, drawnSet.contains(i) ? 1.0 : 0.0))
            }

            let llB = SelfOptimizer.blueLogLoss(probs: snap.blueProbs, actualBlueOneBased: draw.blue)
            let bsB = SelfOptimizer.blueBrier(probs: snap.blueProbs, actualBlueOneBased: draw.blue)
            sumBlueLL += llB
            sumBlueBrier += bsB
            let bIdx = Int(draw.blue - 1)
            for j in 0..<16 {
                blueProbOutcomePairs.append((snap.blueProbs[j], j == bIdx ? 1.0 : 0.0))
            }

            // 3. 降序排名秩检验（并列时确定性打散）
            var rankRng = SeededRNG(seed: SpecialFunctions.sha256UInt64("RANK-\(snap.targetIssue)"))
            let order = (0..<33).map { ($0, snap.redProbs[$0], rankRng.next()) }
                .sorted {
                    if abs($0.1 - $1.1) > 1e-12 { return $0.1 > $1.1 }
                    return $0.2 < $1.2
                }
            var rankMap = [Int](repeating: 1, count: 33)
            for (pos, item) in order.enumerated() {
                rankMap[item.0] = pos + 1
            }
            let drawnRankAvg = Double(drawnSet.reduce(0) { $0 + rankMap[$1] }) / 6.0
            rankMeans.append(drawnRankAvg)

            // 4. Czado 样本收集（20 注推荐命中数）
            let drawMask = draw.redMask
            for t in snap.styleTickets {
                czadoHitSamples.append((t.redMask & drawMask).nonzeroBitCount)
            }
        }

        let n = Double(valid.count)
        let meanSLL = sumSLL / n
        let meanRedBrier = sumRedBrier / n
        let meanBlueLL = sumBlueLL / n
        let meanBlueBrier = sumBlueBrier / n

        let pitNorm = totalPITCount > 0 ? pitBins.map { $0 / totalPITCount } : [Double](repeating: 0.1, count: 10)
        let expPIT = [Double](repeating: totalPITCount / 10.0, count: 10)
        let pitP = totalPITCount >= 30 ? SpecialFunctions.chiSquareGOFPValue(observed: pitBins, expected: expPIT) : 1.0

        let czadoHist = computeCzadoDiscretePITHistogram(obsCounts: czadoHitSamples, cdf: hyperCDF, bins: 10)

        let overallRankMean = rankMeans.reduce(0.0, +) / n
        let rankZ = (overallRankMean - 17.0) / sqrt(12.75 / n)
        let rankP = SpecialFunctions.normalTwoSidedPValue(z: rankZ)

        return CalibrationDeviation(
            settledIssues: valid.count,
            redSubsetLogLoss: meanSLL,
            uniformRedSubsetLogLoss: uniformSubsetLogLoss,
            redSLLSkillBits: (uniformSubsetLogLoss - meanSLL) / log(2.0),
            redLLSS: 1.0 - meanSLL / uniformSubsetLogLoss,
            redBrier: meanRedBrier,
            uniformRedBrier: uniformRedBrier,
            redBSS: 1.0 - meanRedBrier / uniformRedBrier,
            blueLogLoss: meanBlueLL,
            uniformBlueLogLoss: uniformBlueLogLoss,
            blueLLSS: 1.0 - meanBlueLL / uniformBlueLogLoss,
            blueBrier: meanBlueBrier,
            uniformBlueBrier: uniformBlueBrier,
            blueBSS: 1.0 - meanBlueBrier / uniformBlueBrier,
            redPITHistogram: pitNorm,
            redPITUniformityP: pitP,
            czadoHitPITHistogram: czadoHist,
            redRankMean: overallRankMean,
            redRankZ: rankZ,
            redRankPValue: rankP,
            redAdaptiveECE: adaptiveECE(pairs: redProbOutcomePairs, bins: 10),
            blueAdaptiveECE: adaptiveECE(pairs: blueProbOutcomePairs, bins: 10),
            cumulativeRedSkillBitsSeries: cumSkillSeries
        )
    }

    /// 条件伯努利 O(33 * 6) 动态规划：精确计算子集对数损失 SLL 与条件随机化 PIT
    public static func conditionalBernoulliDP(
        redProbs: [Double],
        drawnZeroBased: Set<Int>,
        issue: String
    ) -> (sll: Double, pits: [Double]) {
        let N = 33
        let K = 6
        let weights: [Double] = redProbs.map { p in
            let pm = max(1e-6, min(0.999999, 6.0 * p))
            return pm / (1.0 - pm)
        }
        let logGM = weights.reduce(0.0) { $0 + log(max(1e-12, $1)) } / Double(N)
        let normW = weights.map { max(1e-12, $0) * exp(-logGM) }

        var rng = SeededRNG(seed: SpecialFunctions.sha256UInt64("DP-PIT-\(issue)"))
        var perm = Array(0..<N)
        for i in stride(from: N - 1, through: 1, by: -1) {
            let j = Int(rng.next() % UInt64(i + 1))
            perm.swapAt(i, j)
        }
        let a = perm.map { normW[$0] }
        let y = perm.map { drawnZeroBased.contains($0) ? 1 : 0 }

        var dp = Array(repeating: [Double](repeating: 0.0, count: K + 1), count: N + 1)
        dp[N][0] = 1.0
        for k in stride(from: N - 1, through: 0, by: -1) {
            dp[k][0] = 1.0
            let maxM = min(K, N - k)
            if maxM >= 1 {
                for m in 1...maxM {
                    dp[k][m] = dp[k + 1][m] + a[k] * dp[k + 1][m - 1]
                }
            }
        }

        let zVal = max(1e-300, dp[0][K])
        var sumLogA = 0.0
        for k in 0..<N where y[k] == 1 {
            sumLogA += log(a[k])
        }
        let sll = log(zVal) - sumLogA

        var rem = K
        var pits = [Double]()
        pits.reserveCapacity(N)
        for k in 0..<N {
            let qK: Double
            if rem == 0 {
                qK = 0.0
            } else if rem == N - k {
                qK = 1.0
            } else {
                qK = (a[k] * dp[k + 1][rem - 1]) / max(1e-300, dp[k][rem])
            }
            let v = rng.nextUniform()
            if y[k] == 0 {
                pits.append((1.0 - qK) * v)
            } else {
                pits.append((1.0 - qK) + qK * v)
                rem -= 1
            }
        }
        return (sll, pits)
    }

    private static func computeCzadoDiscretePITHistogram(
        obsCounts: [Int],
        cdf: [Double],
        bins: Int = 10
    ) -> [Double] {
        guard !obsCounts.isEmpty else { return [Double](repeating: 1.0 / Double(bins), count: bins) }
        func avgF(_ u: Double) -> Double {
            var total = 0.0
            for s in obsCounts {
                let idx = max(0, min(6, s))
                let pPrev = idx == 0 ? 0.0 : cdf[idx - 1]
                let pCurr = cdf[idx]
                if u <= pPrev {
                    total += 0.0
                } else if u >= pCurr {
                    total += 1.0
                } else {
                    total += (u - pPrev) / max(1e-12, pCurr - pPrev)
                }
            }
            return total / Double(obsCounts.count)
        }
        return (0..<bins).map { j in
            max(0.0, avgF(Double(j + 1) / Double(bins)) - avgF(Double(j) / Double(bins)))
        }
    }

    private static func adaptiveECE(pairs rawPairs: [(p: Double, y: Double)], bins: Int = 10) -> Double {
        guard !rawPairs.isEmpty else { return 0.0 }
        let sorted = rawPairs.sorted { $0.p < $1.p }
        let n = sorted.count
        var ece = 0.0
        for m in 0..<bins {
            let start = (m * n) / bins
            let end = ((m + 1) * n) / bins
            if end <= start { continue }
            let slice = sorted[start..<end]
            let cnt = Double(slice.count)
            let conf = slice.reduce(0.0) { $0 + $1.p } / cnt
            let acc = slice.reduce(0.0) { $0 + $1.y } / cnt
            ece += (cnt / Double(n)) * abs(acc - conf)
        }
        return ece
    }

    // MARK: - 维度 3：10 项宏观结构偏差

    private static func computeStructureDeviations(
        settledSnaps: [RecommendationSnapshot],
        drawMap: [String: DrawRecord],
        prevDrawMap: [String: UInt64]
    ) -> [StructureDeviation] {
        let lut = MacroLUT.shared
        let exactMoments = exactTheoreticalMoments(lut: lut)

        var recSeries: [MacroMetricKind: [Double]] = Dictionary(uniqueKeysWithValues: MacroMetricKind.allCases.map { ($0, []) })
        var drawSeries: [MacroMetricKind: [Double]] = Dictionary(uniqueKeysWithValues: MacroMetricKind.allCases.map { ($0, []) })
        var recTicketVals: [MacroMetricKind: [Double]] = Dictionary(uniqueKeysWithValues: MacroMetricKind.allCases.map { ($0, []) })

        for snap in settledSnaps {
            guard let draw = drawMap[snap.targetIssue], !snap.styleTickets.isEmpty else { continue }
            let prevMask = prevDrawMap[snap.targetIssue] ?? 0
            let drawMetrics = MacroStructure.extractMetrics(redsOneBased: draw.reds, mask: draw.redMask, prevMask: prevMask)

            var perIssueRec: [MacroMetricKind: Double] = Dictionary(uniqueKeysWithValues: MacroMetricKind.allCases.map { ($0, 0.0) })
            for t in snap.styleTickets {
                let m = MacroStructure.extractMetrics(redsOneBased: t.reds, mask: t.redMask, prevMask: prevMask)
                for kind in MacroMetricKind.allCases {
                    let v = metricValue(m, kind: kind)
                    perIssueRec[kind, default: 0.0] += v
                    recTicketVals[kind, default: []].append(v)
                }
            }
            let cnt = Double(snap.styleTickets.count)
            for kind in MacroMetricKind.allCases {
                recSeries[kind]?.append((perIssueRec[kind] ?? 0.0) / cnt)
                drawSeries[kind]?.append(metricValue(drawMetrics, kind: kind))
            }
        }

        var rawItems: [(kind: MacroMetricKind, meanRec: Double, meanDraw: Double, meanDiff: Double, t: Double, p: Double, fComp: Double, rTrack: Double, trackP: Double)] = []

        for kind in MacroMetricKind.allCases {
            let recs = recSeries[kind] ?? []
            let drws = drawSeries[kind] ?? []
            let allRecTix = recTicketVals[kind] ?? []
            let n = recs.count
            let theory = exactMoments[kind] ?? (mean: 0.0, sd: 1.0)

            guard n >= 2 else {
                rawItems.append((kind, theory.mean, theory.mean, 0.0, 0.0, 1.0, 1.0, 0.0, 1.0))
                continue
            }

            let mRec = recs.reduce(0.0, +) / Double(n)
            let mDrw = drws.reduce(0.0, +) / Double(n)
            let diffs = zip(recs, drws).map { $0 - $1 }
            let meanDiff = diffs.reduce(0.0, +) / Double(n)
            let varDiff = diffs.reduce(0.0) { $0 + ($1 - meanDiff) * ($1 - meanDiff) } / Double(n - 1)
            let se = sqrt(max(1e-12, varDiff) / Double(n))
            let tVal = meanDiff / se
            let pVal = SpecialFunctions.normalTwoSidedPValue(z: tVal)

            let recVar = allRecTix.count >= 2
                ? allRecTix.reduce(0.0) { $0 + ($1 - mRec) * ($1 - mRec) } / Double(allRecTix.count - 1)
                : theory.sd * theory.sd
            let fComp = recVar / max(1e-9, theory.sd * theory.sd)

            let rTrack = pearsonCorrelation(recs, drws)
            let trackP = trackingPermutationPValue(x: recs, y: drws, obsR: rTrack, permutations: 500, seed: UInt64(kind.hashValue.magnitude))

            rawItems.append((kind, mRec, mDrw, meanDiff, tVal, pVal, fComp, rTrack, trackP))
        }

        let adjTrackP = SpecialFunctions.bhFDRAdjustedPValues(rawItems.map(\.trackP))
        let adjDiffP = SpecialFunctions.bhFDRAdjustedPValues(rawItems.map(\.p))

        return rawItems.enumerated().map { idx, item in
            let theory = exactMoments[item.kind] ?? (mean: 0.0, sd: 1.0)
            let overCentered = item.fComp < 0.50 && adjTrackP[idx] > 0.10 && settledSnaps.count >= 15
            return StructureDeviation(
                metric: item.kind,
                label: item.kind.label,
                meanRecommended: item.meanRec,
                meanDrawn: item.meanDraw,
                theoreticalMean: theory.mean,
                theoreticalStdDev: theory.sd,
                meanDiff: item.meanDiff,
                tScore: item.t,
                pValue: item.p,
                varianceCompressionRatio: item.fComp,
                trackingCorrelation: item.rTrack,
                trackingPValue: item.trackP,
                bhAdjustedPValue: adjDiffP[idx],
                isOverCenteredAlert: overCentered
            )
        }
    }

    private static func exactTheoreticalMoments(lut: MacroLUT) -> [MacroMetricKind: (mean: Double, sd: Double)] {
        func moments(_ probs: [Double]) -> (Double, Double) {
            var mu = 0.0
            for (v, p) in probs.enumerated() { mu += Double(v) * p }
            var v2 = 0.0
            for (v, p) in probs.enumerated() {
                let d = Double(v) - mu
                v2 += d * d * p
            }
            return (mu, sqrt(max(1e-12, v2)))
        }
        var zMean = 0.0
        var zVar = 0.0
        for (key, p) in lut.probZone {
            let z1 = key / 100
            let z2 = (key / 10) % 10
            let z3 = key % 10
            let dz = Double((z1 - 2) * (z1 - 2) + (z2 - 2) * (z2 - 2) + (z3 - 2) * (z3 - 2))
            zMean += dz * p
        }
        for (key, p) in lut.probZone {
            let z1 = key / 100
            let z2 = (key / 10) % 10
            let z3 = key % 10
            let dz = Double((z1 - 2) * (z1 - 2) + (z2 - 2) * (z2 - 2) + (z3 - 2) * (z3 - 2))
            zVar += (dz - zMean) * (dz - zMean) * p
        }
        var tMean = 0.0
        var tVar = 0.0
        for (distinctTails, p) in lut.probTail.enumerated() where p > 0 {
            tMean += Double(6 - distinctTails) * p
        }
        for (distinctTails, p) in lut.probTail.enumerated() where p > 0 {
            let d = Double(6 - distinctTails) - tMean
            tVar += d * d * p
        }

        return [
            .sum: moments(lut.probSum),
            .span: moments(lut.probSpan),
            .odd: moments(lut.probOdd),
            .big: moments(lut.probBig),
            .zoneDispersion: (zMean, sqrt(max(1e-12, zVar))),
            .ac: moments(lut.probAC),
            .consecPairs: (10.0 / 11.0, 0.8067),
            .sameTailExcess: (tMean, sqrt(max(1e-12, tVar))),
            .repeatCount: moments(lut.probRepeat),
            .primeLottery: moments(lut.probPrime)
        ]
    }

    private static func metricValue(_ m: MacroMetrics, kind: MacroMetricKind) -> Double {
        switch kind {
        case .sum: return Double(m.sum)
        case .span: return Double(m.span)
        case .odd: return Double(m.oddCount)
        case .big: return Double(m.bigCount)
        case .zoneDispersion:
            let d1 = m.zone1 - 2
            let d2 = m.zone2 - 2
            let d3 = m.zone3 - 2
            return Double(d1 * d1 + d2 * d2 + d3 * d3)
        case .ac: return Double(m.ac)
        case .consecPairs: return Double(m.consecPairs)
        case .sameTailExcess: return Double(6 - m.distinctTails)
        case .repeatCount: return Double(m.repeatCount)
        case .primeLottery: return Double(m.primeLotteryCount)
        }
    }

    private static func pearsonCorrelation(_ x: [Double], _ y: [Double]) -> Double {
        let n = min(x.count, y.count)
        guard n >= 2 else { return 0.0 }
        let mx = x.prefix(n).reduce(0.0, +) / Double(n)
        let my = y.prefix(n).reduce(0.0, +) / Double(n)
        var num = 0.0
        var dx2 = 0.0
        var dy2 = 0.0
        for i in 0..<n {
            let dx = x[i] - mx
            let dy = y[i] - my
            num += dx * dy
            dx2 += dx * dx
            dy2 += dy * dy
        }
        let denom = sqrt(dx2 * dy2)
        return denom > 1e-12 ? (num / denom) : 0.0
    }

    private static func trackingPermutationPValue(
        x: [Double],
        y: [Double],
        obsR: Double,
        permutations: Int,
        seed: UInt64
    ) -> Double {
        let n = min(x.count, y.count)
        guard n >= 4 else { return 1.0 }
        var rng = SeededRNG(seed: seed == 0 ? 1 : seed)
        var shuffled = Array(y.prefix(n))
        var extreme = 0
        for _ in 0..<permutations {
            for i in stride(from: n - 1, through: 1, by: -1) {
                let j = Int(rng.next() % UInt64(i + 1))
                shuffled.swapAt(i, j)
            }
            let r = pearsonCorrelation(x, shuffled)
            if r >= obsR - 1e-12 { extreme += 1 }
        }
        return Double(1 + extreme) / Double(permutations + 1)
    }

    private struct SettledArmTicket {
        let reds: [UInt8]
        let redMask: UInt64
        let blue: UInt8
        let multiplier: Int
        let antiCrowdingScore: Double
        let modeledEV: Double
        let snapshotTicket: SnapshotTicket?
    }

    // MARK: - 维度 4：策略对照与序贯证据

    private static func computeCohortComparisons(
        settledSnaps: [RecommendationSnapshot],
        drawMap: [String: DrawRecord],
        tunerState: AutoTunerState,
        extractTickets: (DeviationCohort, RecommendationSnapshot) -> [SettledArmTicket]
    ) -> [CohortComparison] {
        let stylePairs: [(DeviationCohort, DeviationCohort, RecommendationStyle?)] = [
            (.unifiedOptimal, .randomControl, nil),
            (.shadowBest, .randomControl, nil),
            (.compositeOptimal, .randomControl, .compositeOptimal),
            (.classicCold, .randomControl, .classicCold),
            (.balancedShape, .randomControl, .balancedShape),
            (.antiCrowdingEV, .randomControl, .antiCrowdingEV),
            (.allRecommended, .randomControl, nil),
            (.purchased, .unpicked, nil)
        ]

        struct RawComparison {
            let a: DeviationCohort
            let b: DeviationCohort
            let style: RecommendationStyle?
            let issues: Int
            let meanDiff: Double
            let permP: Double
            let eUp: Double
            let eDown: Double
            let prplLo: Double
            let prplHi: Double
        }

        var rawList: [RawComparison] = []
        for (a, b, style) in stylePairs {
            var diffs: [Double] = []
            var eUpLocal = EProcessState(m0: 0.5, priorVar: AutoTuner.priorVarU, method: style != nil ? .agrapa : .ons, direction: 1.0)
            var eDnLocal = EProcessState(m0: 0.5, priorVar: AutoTuner.priorVarU, method: style != nil ? .agrapa : .ons, direction: -1.0)
            var csLocal = PrPlEBState(alpha: 0.05, c: 0.5)

            for snap in settledSnaps {
                guard let draw = drawMap[snap.targetIssue] else { continue }
                let listA = extractTickets(a, snap)
                let listB = extractTickets(b, snap)
                guard !listA.isEmpty && !listB.isEmpty else { continue }

                let mask = draw.redMask
                let mA = Double(listA.reduce(0) { $0 + ($1.redMask & mask).nonzeroBitCount }) / Double(listA.count)
                let mB = Double(listB.reduce(0) { $0 + ($1.redMask & mask).nonzeroBitCount }) / Double(listB.count)
                let d = mA - mB
                diffs.append(d)

                let u = ((d / 6.0) + 1.0) * 0.5
                _ = eUpLocal.update(x: u)
                _ = eDnLocal.update(x: u)
                _ = csLocal.update(y: u)
            }

            let meanDiff = diffs.isEmpty ? 0.0 : diffs.reduce(0.0, +) / Double(diffs.count)
            let permP = diffs.isEmpty ? 1.0 : SequentialEvidence.signFlipPermutationPValue(
                pairedDiffs: diffs,
                permutations: 2000,
                twoSided: a == .purchased,
                seed: SpecialFunctions.sha256UInt64("\(a.rawValue)-\(b.rawValue)")
            )

            // 4 个流派直接优先读取持久化 tunerState 的当前序贯 e 值与 PrPl-EB 置信序列
            let finalEUp: Double
            let finalEDn: Double
            let finalCS: (Double, Double)
            if let st = style, tunerState.settledIssuesCount > 0,
               let eu = tunerState.eUp[st.rawValue],
               let ed = tunerState.eDown[st.rawValue],
               let cs = tunerState.csDiff[st.rawValue] {
                finalEUp = eu.eValue
                finalEDn = ed.eValue
                finalCS = cs.pairedRedDiffInterval
            } else if a == .purchased, tunerState.settledIssuesCount > 0, tunerState.eUserPickUp.t > 0 {
                finalEUp = tunerState.eUserPickUp.eValue
                finalEDn = tunerState.eUserPickDown.eValue
                finalCS = tunerState.csUserPick.pairedRedDiffInterval
            } else {
                finalEUp = eUpLocal.eValue
                finalEDn = eDnLocal.eValue
                finalCS = csLocal.pairedRedDiffInterval
            }

            rawList.append(RawComparison(
                a: a,
                b: b,
                style: style,
                issues: diffs.count,
                meanDiff: meanDiff,
                permP: permP,
                eUp: finalEUp,
                eDown: finalEDn,
                prplLo: finalCS.0,
                prplHi: finalCS.1
            ))
        }

        // 仅对 4 流派执行 Holm 与 e-BH 多重比较校正
        let styleIndices = rawList.indices.filter { rawList[$0].style != nil }
        let stylePs = styleIndices.map { rawList[$0].permP }
        let styleEs = styleIndices.map { rawList[$0].eUp }
        let holmFlags = SpecialFunctions.holmRejected(stylePs, alpha: 0.05)
        let (ebhFlags, _) = SequentialEvidence.eBH(eValues: styleEs, alpha: 0.05)

        var holmMap: [Int: Bool] = [:]
        var ebhMap: [Int: Bool] = [:]
        for (pos, rawIdx) in styleIndices.enumerated() {
            holmMap[rawIdx] = holmFlags[pos]
            ebhMap[rawIdx] = ebhFlags[pos]
        }

        return rawList.enumerated().map { idx, r in
            let isEBH = ebhMap[idx] ?? false
            let label: String
            if isEBH {
                label = "样本外统计显著（已通过 e-BH 门控，仍受熔断监控）"
            } else if r.eUp >= 20.0 {
                label = "单项提示（e≥20），尚未通过多重比较门控"
            } else if r.eUp >= 5.0 {
                label = "轻微随机波动（未达显著门槛）"
            } else {
                label = "无统计证据（视同纯随机）"
            }
            return CohortComparison(
                cohortA: r.a,
                cohortB: r.b,
                settledIssues: r.issues,
                pairedMeanDiffRed: r.meanDiff,
                permutationPValue: r.permP,
                holmRejected: holmMap[idx] ?? (r.permP <= 0.05),
                eValueUp: r.eUp,
                eValueDown: r.eDown,
                eBHRejected: isEBH,
                prplEBLower: r.prplLo,
                prplEBUpper: r.prplHi,
                evidenceLabel: label
            )
        }
    }

    // MARK: - 维度 5：经济回报与预算纪律

    private static func computeEconomics(
        purchasedTickets: [SavedTicket],
        draws: [DrawRecord],
        drawMap: [String: DrawRecord],
        budgetConfig: MonthlyBudgetConfig
    ) -> EconomicDeviation {
        let ledger = PrizeEvaluator.computeLedger(tickets: purchasedTickets, budgetConfig: budgetConfig)
        var totalCost = 0.0
        var totalNetWon = 0.0
        var realizedFixed = 0.0
        var expectedFixed = 0.0
        var modeledEVGain = 0.0
        var taxEvents = 0

        struct IssueFixed {
            let realized: Double
            let expected: Double
        }
        var perIssueFixed: [IssueFixed] = []

        let byIssue = Dictionary(grouping: purchasedTickets, by: \.targetIssue)
        let sortedIssues = byIssue.keys.sorted()

        for issue in sortedIssues {
            guard let tix = byIssue[issue] else { continue }
            var issueCost = 0.0
            var issueRealizedFix = 0.0
            var issueExpectedFix = 0.0
            var issueGrossTotal = 0.0

            let draw = drawMap[issue]
            let fuyun = draw.map { $0.isSpecialProvisionActive && $0.issue >= DrawRecord.specialProvisionCutoffIssue } ?? false
            let singleFixEV = fuyun ? 0.733897 : 0.486310

            for t in tix {
                issueCost += t.betCost
                totalCost += t.betCost

                let ac = t.antiCrowdingScoreAtEntry ?? 50.0
                let evRes = AntiCrowdingEV.simulateAfterTaxEV(
                    antiCrowdingScore: ac,
                    poolAmountYuan: draw?.poolAmount ?? 1_200_000_000.0,
                    isSpecialProvisionActive: fuyun
                )
                modeledEVGain += (evRes.totalAfterTaxEV - evRes.uniformRandomEV) * Double(t.multiplier)

                if let draw {
                    let prize = t.verifiedPrize ?? PrizeEvaluator.evaluate(
                        ticketReds: t.reds,
                        ticketBlue: t.blue,
                        multiplier: t.multiplier,
                        against: draw
                    )
                    totalNetWon += prize.netTotal
                    issueGrossTotal += prize.grossTotal
                    if !prize.tier.isFloating && prize.tier != .none {
                        realizedFixed += prize.grossTotal
                        issueRealizedFix += prize.grossTotal
                    }
                    expectedFixed += singleFixEV * Double(t.multiplier)
                    issueExpectedFix += singleFixEV * Double(t.multiplier)
                }
            }

            if issueGrossTotal > 10_000.0 || tix.contains(where: { $0.multiplier == 4 || $0.multiplier >= 51 }) {
                taxEvents += 1
            }
            if draw != nil && issueExpectedFix > 0 {
                perIssueFixed.append(IssueFixed(realized: issueRealizedFix, expected: issueExpectedFix))
            }
        }

        let fixROI = expectedFixed > 0 ? (realizedFixed - expectedFixed) / expectedFixed : 0.0
        let fixCI: (Double, Double)
        if perIssueFixed.count >= 30 {
            fixCI = SequentialEvidence.clusterBootstrapBCaGeneral(
                count: perIssueFixed.count,
                stat: { indices in
                    var r = 0.0
                    var e = 0.0
                    for idx in indices {
                        r += perIssueFixed[idx].realized
                        e += perIssueFixed[idx].expected
                    }
                    return e > 0 ? (r - e) / e : 0.0
                },
                B: 1000,
                seed: 404
            )
        } else {
            fixCI = (fixROI, fixROI)
        }

        // 连续未中奖连败期数与追损判定
        let settledPurchasedIssues = sortedIssues.filter { drawMap[$0] != nil }.sorted(by: >)
        var lossStreak = 0
        for issue in settledPurchasedIssues {
            guard let tix = byIssue[issue], let draw = drawMap[issue] else { continue }
            let anyWin = tix.contains {
                let p = $0.verifiedPrize ?? PrizeEvaluator.evaluate(ticketReds: $0.reds, ticketBlue: $0.blue, multiplier: $0.multiplier, against: draw)
                return p.tier != .none
            }
            if anyWin { break }
            lossStreak += 1
        }

        var lossChasing = false
        if lossStreak >= 5, let latestIssue = sortedIssues.last, let latestTix = byIssue[latestIssue] {
            let latestCost = latestTix.reduce(0.0) { $0 + $1.betCost }
            let recentCosts = sortedIssues.dropLast().suffix(10).compactMap { iss -> Double? in
                byIssue[iss]?.reduce(0.0) { $0 + $1.betCost }
            }
            let avgRecent = recentCosts.isEmpty ? 2.0 : (recentCosts.reduce(0.0, +) / Double(recentCosts.count))
            if latestCost >= 2.0 * avgRecent && latestCost > 2.0 {
                lossChasing = true
            }
        }

        return EconomicDeviation(
            totalPurchasedTickets: purchasedTickets.count,
            totalPurchasedBets: ledger.totalPurchasedBets,
            totalCost: totalCost,
            totalNetWon: totalNetWon,
            netCashFlow: totalNetWon - totalCost,
            realizedFixedPrizeWon: realizedFixed,
            expectedFixedPrizeWon: expectedFixed,
            fixedPrizeROIDeviation: fixROI,
            fixedPrizeROICI95Lower: fixCI.0,
            fixedPrizeROICI95Upper: fixCI.1,
            realizedNetReturnRate: totalCost > 0 ? totalNetWon / totalCost : 0.0,
            modeledAntiCrowdingEVGainYuan: modeledEVGain,
            currentMonthCost: ledger.currentMonthCost,
            monthlyLimit: ledger.monthlyLimit,
            budgetUtilization: ledger.budgetUtilization,
            multiplierTaxEvents: taxEvents,
            consecutiveLossStreak: lossStreak,
            lossChasingAlert: lossChasing
        )
    }

    // MARK: - 统计功效与样本量进度

    private static func computePowerStatus(
        settledIssues: Int,
        effectiveRedSamples: Double,
        avgDEFFRed: Double
    ) -> PowerStatus {
        let deff = max(1.0, avgDEFFRed)
        let seqMult = 2.05
        let mPerIssue = 20.0
        let zAlpha = 1.6448536 // 单侧 alpha = 0.05
        let zBeta = 0.8416212  // 功效 80%
        let sd0 = sqrt(varianceRedHits)

        func requiredDraws(relLift: Double) -> Int {
            let delta = expectedRedHits * relLift
            let nFixed = ceil(pow((zAlpha + zBeta) * sd0 / delta, 2.0))
            return max(1, Int(ceil(nFixed * deff * seqMult / mPerIssue)))
        }

        let req5 = requiredDraws(relLift: 0.05)
        let req10 = requiredDraws(relLift: 0.10)
        return PowerStatus(
            settledIssues: settledIssues,
            effectiveRedSamples: effectiveRedSamples,
            avgDEFFRed: deff,
            requiredDrawsFor5PctRedLift: req5,
            requiredYearsFor5PctRedLift: Double(req5) / 153.0,
            requiredDrawsFor10PctRedLift: req10,
            requiredYearsFor10PctRedLift: Double(req10) / 153.0,
            progressTo10PctLift: min(1.0, Double(settledIssues) / Double(req10))
        )
    }

    private static func buildHonestSummary(
        settledIssues: Int,
        hits: [HitDeviation],
        calibration: CalibrationDeviation,
        comparisons: [CohortComparison],
        economics: EconomicDeviation,
        tunerState: AutoTunerState,
        power: PowerStatus
    ) -> [String] {
        var lines: [String] = []
        if settledIssues == 0 {
            lines.append("尚无已开奖期前快照。每次生成当期推荐时会自动固化 20 注推荐 + 20 注随机对照组，开奖同步后自动开始五维偏差分析。")
            return lines
        }

        let allRec = hits.first { $0.cohort == .allRecommended }
        let ctrl = hits.first { $0.cohort == .randomControl }
        if let r = allRec, let c = ctrl {
            lines.append(String(
                format: "已结算 %d 期：全部推荐均红 %.3f（偏差 %+.1f%%）vs 机选对照 %.3f（理论 %.3f）。",
                settledIssues, r.meanRedHits, r.redDeviationRate * 100.0, c.meanRedHits, expectedRedHits
            ))
        }

        let sigStyles = comparisons.filter { $0.eBHRejected }
        if sigStyles.isEmpty {
            lines.append("闭环状态【\(tunerState.regimeState.rawValue)】：尚未突破 e-BH 序贯门控（需 E↑≥80），首推严格锁定为「反拥挤税后 EV 最高」。")
        } else {
            let names = sigStyles.map(\.cohortA.title).joined(separator: "、")
            lines.append("闭环状态【\(tunerState.regimeState.rawValue)】：\(names) 突破 e-BH 门控，已启用有界收缩权重（仍受下行熔断实时监控）。")
        }

        if calibration.settledIssues >= 10 {
            lines.append(String(
                format: "概率校准：红球 SLL 技能分 %+.4f bits/期（BSS %+.2f%%），DP-PIT 均匀性 p=%.3f。",
                calibration.redSLLSkillBits, calibration.redBSS * 100.0, calibration.redPITUniformityP
            ))
        }

        lines.append(String(
            format: "功效进度：当前 %d/%d 期（检出 +10%% 红球提升约需 %.1f 年，有效样本 %.1f 注，DEFF=%.2f）。",
            settledIssues, power.requiredDrawsFor10PctRedLift, power.requiredYearsFor10PctRedLift,
            power.effectiveRedSamples, power.avgDEFFRed
        ))

        if economics.lossChasingAlert {
            lines.append("⚠️ 追损预警：已连续 \(economics.consecutiveLossStreak) 期未中且当期投注翻倍，建议回归平注 1 倍并严守月度预算。")
        }

        return lines
    }

    // MARK: - Mac 命令行 Markdown 报告

    public static func renderMarkdownReport(vault: VaultSnapshot, draws: [DrawRecord]) -> String {
        let report = analyze(
            snapshots: vault.snapshots,
            tickets: vault.tickets,
            draws: draws,
            tunerState: vault.tunerState,
            budgetConfig: vault.budgetConfig
        )
        let fmt = ISO8601DateFormatter()
        var lines: [String] = []
        lines.append("# SSQQuant 购彩偏差分析与闭环自进化报告")
        lines.append("")
        lines.append("- 生成时间：`\(fmt.string(from: Date()))`")
        lines.append("- 数据来源端：`\(vault.deviceName)`（已结算快照 **\(report.settledIssues)** 期，全量开奖 **\(draws.count)** 期）")
        lines.append("- 闭环控制器：`\(vault.tunerState.versionTag)` · 状态：**\(vault.tunerState.regimeState.rawValue)** · 温度缩放 `\(String(format: "%.2f", vault.tunerState.temperatureScale))`")
        lines.append("")
        lines.append("## 0. 如实结论与统计功效进度")
        lines.append("")
        for s in report.honestSummary {
            lines.append("- \(s)")
        }
        lines.append(String(format: "- 检出 +5%% 红球提升所需期数：**%d 期**（约 %.1f 年）；检出 +10%% 所需：**%d 期**（约 %.1f 年）。",
                            report.power.requiredDrawsFor5PctRedLift, report.power.requiredYearsFor5PctRedLift,
                            report.power.requiredDrawsFor10PctRedLift, report.power.requiredYearsFor10PctRedLift))
        lines.append("")
        lines.append("## 1. 命中偏差（含 2026 双状态对齐与机选对照组）")
        lines.append("")
        lines.append("| 组别 | 注数(期数) | 均红命中 [95% CI] | 红偏差率 | 蓝命中率 [95% CI] | 任一奖 SMR | 有效样本(红) |")
        lines.append("| :--- | :--- | :--- | :--- | :--- | :--- | :--- |")
        for h in report.hits where h.settledIssues > 0 {
            lines.append(String(
                format: "| %@ | %d (%d期) | %.3f [%.3f, %.3f] | %+.1f%% | %.1f%% [%.1f%%, %.1f%%] | %.2fx | %.1f |",
                h.cohort.title, h.ticketCount, h.settledIssues,
                h.meanRedHits, h.redCI95Lower, h.redCI95Upper,
                h.redDeviationRate * 100.0,
                h.blueHitRate * 100.0, h.blueCI95Lower * 100.0, h.blueCI95Upper * 100.0,
                h.anyPrizeSMR, h.effectiveSampleSizeRed
            ))
        }
        lines.append("")
        lines.append("## 2. 概率校准（条件伯努利 DP-SLL / PIT / 秩检验 / ECE）")
        lines.append("")
        let cal = report.calibration
        lines.append(String(format: "- 红球精确子集对数损失 SLL：%.4f nats（均匀基线 %.4f），Skill = %+.4f bits/期（LLSS %+.2f%%）",
                            cal.redSubsetLogLoss, cal.uniformRedSubsetLogLoss, cal.redSLLSkillBits, cal.redLLSS * 100.0))
        lines.append(String(format: "- 红球 33 维 Brier：%.4f（均匀 4.9091），BSS = %+.2f%% | 自适应 ECE = %.4f",
                            cal.redBrier, cal.redBSS * 100.0, cal.redAdaptiveECE))
        lines.append(String(format: "- 蓝球 LL：%.4f（BSS %+.2f%%, ECE %.4f） | 降序秩均值：%.2f（Z=%+.2f, p=%.3f） | DP-PIT 均匀性 p=%.3f",
                            cal.blueLogLoss, cal.blueBSS * 100.0, cal.blueAdaptiveECE,
                            cal.redRankMean, cal.redRankZ, cal.redRankPValue, cal.redPITUniformityP))
        lines.append("")
        lines.append("## 3. 10 项宏观结构偏差")
        lines.append("")
        lines.append("| 指标 | 推荐均值 | 开奖均值 | 理论均值±标准差 | 方差压缩比 F_comp | 动态追踪 r | BH-q |")
        lines.append("| :--- | :--- | :--- | :--- | :--- | :--- | :--- |")
        for st in report.structure {
            let flag = st.isOverCenteredAlert ? " ⚠️过度居中" : ""
            lines.append(String(
                format: "| %@%@ | %.2f | %.2f | %.2f ± %.2f | %.2f | %+.2f (p=%.3f) | %.3f |",
                st.label, flag, st.meanRecommended, st.meanDrawn, st.theoreticalMean, st.theoreticalStdDev,
                st.varianceCompressionRatio, st.trackingCorrelation, st.trackingPValue, st.bhAdjustedPValue
            ))
        }
        lines.append("")
        lines.append("## 4. 策略对照与序贯 e-BH 证据")
        lines.append("")
        lines.append("| 对照 | 期数 | 配对红差 | 95% PrPl-EB 序列 | 置换 p | 上行 E↑ | 下行 E↓ | e-BH | 语义判定 |")
        lines.append("| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |")
        for c in report.comparisons {
            lines.append(String(
                format: "| %@ vs %@ | %d | %+.3f | [%+.2f, %+.2f] | %.4f | %.2f | %.2f | %@ | %@ |",
                c.cohortA.title, c.cohortB.title, c.settledIssues, c.pairedMeanDiffRed,
                c.prplEBLower, c.prplEBUpper, c.permutationPValue,
                c.eValueUp, c.eValueDown, c.eBHRejected ? "YES" : "NO", c.evidenceLabel
            ))
        }
        lines.append("")
        lines.append("## 5. 经济回报与预算纪律")
        lines.append("")
        let ec = report.economics
        lines.append(String(format: "- 实买注单：%d 单（%d 注） | 累计投入：¥%.2f | 税后回款：¥%.2f | 净现金流：%@¥%.2f（实测返奖率 %.1f%%）",
                            ec.totalPurchasedTickets, ec.totalPurchasedBets, ec.totalCost, ec.totalNetWon,
                            ec.netCashFlow >= 0 ? "+" : "-", abs(ec.netCashFlow), ec.realizedNetReturnRate * 100.0))
        lines.append(String(format: "- 可检验固定奖 ROI 偏差：%+.1f%% [95%% CI: %+.1f%%, %+.1f%%]（实得 ¥%.2f vs 状态对齐理论 ¥%.2f）",
                            ec.fixedPrizeROIDeviation * 100.0, ec.fixedPrizeROICI95Lower * 100.0, ec.fixedPrizeROICI95Upper * 100.0,
                            ec.realizedFixedPrizeWon, ec.expectedFixedPrizeWon))
        lines.append(String(format: "- 反拥挤税后 EV 估计增量：%+.2f 元（⚠️ 仅模型估计，个人尺度不可实证）", ec.modeledAntiCrowdingEVGainYuan))
        lines.append(String(format: "- 本月预算：¥%.0f / ¥%.0f（%.0f%%） | 万元个税悬崖事件：%d 次 | 当前连败：%d 期",
                            ec.currentMonthCost, ec.monthlyLimit, ec.budgetUtilization * 100.0,
                            ec.multiplierTaxEvents, ec.consecutiveLossStreak))
        lines.append("")
        lines.append("## 6. 最近自动调权轨迹（最多 10 期）")
        lines.append("")
        if vault.tunerState.history.isEmpty {
            lines.append("- 暂无自动闭环结算记录")
        } else {
            for h in vault.tunerState.history.prefix(10) {
                lines.append(String(format: "- 期号 `%@` [%@] E↑=%.2f E↓=%.2f CUSUM=%.2f：%@",
                                    h.issue, h.state.rawValue, h.maxUpwardE, h.maxDownwardE, h.maxCUSUM, h.note))
            }
        }
        lines.append("")
        return lines.joined(separator: "\n")
    }
}

