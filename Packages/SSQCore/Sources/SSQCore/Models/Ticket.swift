import Foundation

/// 引擎生成的单注推荐组合
public struct RecommendedTicket: Codable, Sendable, Equatable, Identifiable {
    public let id: UUID
    public let reds: [UInt8]
    public let blue: UInt8
    public let style: RecommendationStyle
    public let totalObjectiveScore: Double
    public let factorLogProb: Double
    public let structureScore: Double
    public let antiCrowdingScore: Double
    public let macroMetrics: MacroMetrics
    public let summaryReason: String

    public init(
        id: UUID = UUID(),
        reds: [UInt8],
        blue: UInt8,
        style: RecommendationStyle,
        totalObjectiveScore: Double,
        factorLogProb: Double,
        structureScore: Double,
        antiCrowdingScore: Double,
        macroMetrics: MacroMetrics,
        summaryReason: String
    ) {
        self.id = id
        self.reds = reds.sorted()
        self.blue = blue
        self.style = style
        self.totalObjectiveScore = totalObjectiveScore
        self.factorLogProb = factorLogProb
        self.structureScore = structureScore
        self.antiCrowdingScore = antiCrowdingScore
        self.macroMetrics = macroMetrics
        self.summaryReason = summaryReason
    }

    public var formattedString: String {
        let redText = reds.map { String(format: "%02d", $0) }.joined(separator: " ")
        return "\(redText) + \(String(format: "%02d", blue))"
    }
}

/// 2026 双色球官方奖级
public enum PrizeTier: String, Codable, Sendable, CaseIterable {
    case first = "一等奖"
    case second = "二等奖"
    case third = "三等奖"
    case fourth = "四等奖"
    case fifth = "五等奖"
    case sixth = "六等奖"
    case fortune = "福运奖"
    case none = "未中奖"

    public var isFloating: Bool {
        self == .first || self == .second
    }
}

/// 单注/倍投验奖结果（含 2024 年 12 号公告个人所得税口径）
public struct PrizeResult: Codable, Sendable, Equatable {
    public let drawIssue: String
    public let tier: PrizeTier
    public let redHits: Int
    public let blueHit: Bool
    public let multiplier: Int
    public let grossPerBet: Double
    public let grossTotal: Double
    public let taxAmount: Double
    public let netTotal: Double
    public let isSpecialProvisionUsed: Bool

    public init(
        drawIssue: String,
        tier: PrizeTier,
        redHits: Int,
        blueHit: Bool,
        multiplier: Int,
        grossPerBet: Double,
        grossTotal: Double,
        taxAmount: Double,
        netTotal: Double,
        isSpecialProvisionUsed: Bool
    ) {
        self.drawIssue = drawIssue
        self.tier = tier
        self.redHits = redHits
        self.blueHit = blueHit
        self.multiplier = multiplier
        self.grossPerBet = grossPerBet
        self.grossTotal = grossTotal
        self.taxAmount = taxAmount
        self.netTotal = netTotal
        self.isSpecialProvisionUsed = isSpecialProvisionUsed
    }
}

/// 选号来源分类
public enum TicketSource: String, Codable, Sendable, CaseIterable, Identifiable {
    case recommended = "算法推荐"
    case manual = "纯自选"
    case quickPick = "机选"

    public var id: String { rawValue }
}

/// 用户收藏 / 实买选号本记录
public struct SavedTicket: Codable, Sendable, Equatable, Identifiable {
    public let id: UUID
    public let createdAt: Date
    public var updatedAt: Date
    public var targetIssue: String
    public var reds: [UInt8]
    public var blue: UInt8
    public var multiplier: Int
    public var style: RecommendationStyle?
    public var source: TicketSource
    public var policyVersionTag: String?
    public var antiCrowdingScoreAtEntry: Double?
    public var structureScoreAtEntry: Double?
    public var isPurchased: Bool
    public var isDeleted: Bool
    public var note: String
    public var verifiedPrize: PrizeResult?
    public var snapshotTicketID: UUID?

    private enum CodingKeys: String, CodingKey {
        case id
        case createdAt
        case updatedAt
        case targetIssue
        case reds
        case blue
        case multiplier
        case style
        case source
        case policyVersionTag
        case antiCrowdingScoreAtEntry
        case structureScoreAtEntry
        case isPurchased
        case isDeleted
        case note
        case verifiedPrize
        case snapshotTicketID
    }

    public init(
        id: UUID = UUID(),
        createdAt: Date = Date(),
        updatedAt: Date? = nil,
        targetIssue: String,
        reds: [UInt8],
        blue: UInt8,
        multiplier: Int = 1,
        style: RecommendationStyle? = nil,
        source: TicketSource? = nil,
        policyVersionTag: String? = nil,
        antiCrowdingScoreAtEntry: Double? = nil,
        structureScoreAtEntry: Double? = nil,
        isPurchased: Bool = false,
        isDeleted: Bool = false,
        note: String = "",
        verifiedPrize: PrizeResult? = nil,
        snapshotTicketID: UUID? = nil
    ) {
        self.id = id
        self.createdAt = createdAt
        self.updatedAt = updatedAt ?? createdAt
        self.targetIssue = targetIssue
        self.reds = reds.sorted()
        self.blue = blue
        self.multiplier = max(1, min(99, multiplier))
        self.style = style
        self.source = source ?? (style != nil ? .recommended : .manual)
        self.policyVersionTag = policyVersionTag
        self.antiCrowdingScoreAtEntry = antiCrowdingScoreAtEntry
        self.structureScoreAtEntry = structureScoreAtEntry
        self.isPurchased = isPurchased
        self.isDeleted = isDeleted
        self.note = note
        self.verifiedPrize = verifiedPrize
        self.snapshotTicketID = snapshotTicketID
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let id = try c.decode(UUID.self, forKey: .id)
        let createdAt = try c.decode(Date.self, forKey: .createdAt)
        let updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt) ?? createdAt
        let targetIssue = try c.decode(String.self, forKey: .targetIssue)
        let reds = try c.decode([UInt8].self, forKey: .reds).sorted()
        let blue = try c.decode(UInt8.self, forKey: .blue)
        let multiplier = max(1, min(99, try c.decodeIfPresent(Int.self, forKey: .multiplier) ?? 1))
        let style = try c.decodeIfPresent(RecommendationStyle.self, forKey: .style)
        let source = try c.decodeIfPresent(TicketSource.self, forKey: .source) ?? (style != nil ? .recommended : .manual)
        let policyVersionTag = try c.decodeIfPresent(String.self, forKey: .policyVersionTag)
        let antiCrowdingScoreAtEntry = try c.decodeIfPresent(Double.self, forKey: .antiCrowdingScoreAtEntry)
        let structureScoreAtEntry = try c.decodeIfPresent(Double.self, forKey: .structureScoreAtEntry)
        let isPurchased = try c.decodeIfPresent(Bool.self, forKey: .isPurchased) ?? false
        let isDeleted = try c.decodeIfPresent(Bool.self, forKey: .isDeleted) ?? false
        let note = try c.decodeIfPresent(String.self, forKey: .note) ?? ""
        let verifiedPrize = try c.decodeIfPresent(PrizeResult.self, forKey: .verifiedPrize)
        let snapshotTicketID = try c.decodeIfPresent(UUID.self, forKey: .snapshotTicketID)

        self.id = id
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.targetIssue = targetIssue
        self.reds = reds
        self.blue = blue
        self.multiplier = multiplier
        self.style = style
        self.source = source
        self.policyVersionTag = policyVersionTag
        self.antiCrowdingScoreAtEntry = antiCrowdingScoreAtEntry
        self.structureScoreAtEntry = structureScoreAtEntry
        self.isPurchased = isPurchased
        self.isDeleted = isDeleted
        self.note = note
        self.verifiedPrize = verifiedPrize
        self.snapshotTicketID = snapshotTicketID
    }

    public var betCost: Double {
        Double(multiplier) * 2.0
    }

    public var formattedString: String {
        let redText = reds.map { String(format: "%02d", $0) }.joined(separator: " ")
        return "\(redText) + \(String(format: "%02d", blue))"
    }
}

public struct MonthlyBudgetConfig: Codable, Sendable, Equatable {
    public var monthlyLimitYuan: Double

    public init(monthlyLimitYuan: Double = 200.0) {
        self.monthlyLimitYuan = max(20.0, monthlyLimitYuan)
    }
}

public struct LedgerSummary: Codable, Sendable, Equatable {
    public let totalCost: Double
    public let totalNetWon: Double
    public let netProfit: Double
    public let currentMonthCost: Double
    public let monthlyLimit: Double
    public let budgetUtilization: Double
    public let winCount: Int
    public let totalPurchasedBets: Int
}
