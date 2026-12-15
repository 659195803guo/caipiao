import Foundation

/// 双色球历史开奖记录
public struct DrawRecord: Codable, Sendable, Equatable, Identifiable, Hashable {
    public var id: String { issue }

    /// 7 位期号（如 "2026143"）
    public let issue: String
    /// 开奖日期 YYYY-MM-DD
    public let date: String
    /// 1-based 升序 6 个红球（01...33）
    public let reds: [UInt8]
    /// 1-based 蓝球（01...16）
    public let blue: UInt8
    /// 当期奖池滚存余额（元）
    public let poolAmount: Double?
    /// 2026 年 2 月 1 日（第 2026014 期）新规特别规定（福运奖 3+0=5 元）滞回状态
    public let isSpecialProvisionActive: Bool

    /// 2026 新规生效边界期号
    public static let specialProvisionCutoffIssue = "2026014"
    public static let specialOnThreshold: Double = 1_500_000_000.0
    public static let specialOffThreshold: Double = 300_000_000.0

    public init(
        issue: String,
        date: String,
        reds: [UInt8],
        blue: UInt8,
        poolAmount: Double? = nil,
        isSpecialProvisionActive: Bool = false
    ) {
        self.issue = DrawRecord.normalizeIssue(issue)
        self.date = date
        self.reds = reds.sorted()
        self.blue = blue
        self.poolAmount = poolAmount
        self.isSpecialProvisionActive = isSpecialProvisionActive
    }

    public static func normalizeIssue(_ raw: String) -> String {
        let digits = raw.filter(\.isNumber)
        if digits.count == 5 {
            return "20" + digits
        }
        return digits.isEmpty ? raw.trimmingCharacters(in: .whitespacesAndNewlines) : digits
    }

    /// 严格 0-based 位掩码（bits 0...32 对应红球 01...33）
    public var redMask: UInt64 {
        var mask: UInt64 = 0
        for r in reds where r >= 1 && r <= 33 {
            mask |= (UInt64(1) << UInt64(r - 1))
        }
        return mask
    }

    /// 0-based 红球索引（0...32）
    public var redsZeroBased: [UInt8] {
        reds.map { $0 &- 1 }
    }

    /// 0-based 蓝球索引（0...15）
    public var blueZeroBased: UInt8 {
        blue &- 1
    }

    public var isValid: Bool {
        reds.count == 6
            && Set(reds).count == 6
            && reds.allSatisfy { $0 >= 1 && $0 <= 33 }
            && (1...16).contains(blue)
            && !issue.isEmpty
    }

    /// 依据 2026 新规滞回双阈值状态机批量重算历史状态（输入可乱序，返回按期号升序或降序）
    public static func applyHysteresisStates(
        to draws: [DrawRecord],
        descending: Bool = true
    ) -> [DrawRecord] {
        var map: [String: DrawRecord] = [:]
        for d in draws where d.isValid {
            map[d.issue] = d
        }
        let ascending = map.values.sorted { $0.issue < $1.issue }
        var result: [DrawRecord] = []
        result.reserveCapacity(ascending.count)

        var active = false
        for d in ascending {
            if d.issue < specialProvisionCutoffIssue {
                active = false
            } else if let pool = d.poolAmount {
                if pool >= specialOnThreshold {
                    active = true
                } else if pool < specialOffThreshold {
                    active = false
                }
            } else {
                // 若未提供奖池金额且传入记录已有明确状态，在 2026014 之后沿用前置或记录值
                active = active || d.isSpecialProvisionActive
            }
            result.append(
                DrawRecord(
                    issue: d.issue,
                    date: d.date,
                    reds: d.reds,
                    blue: d.blue,
                    poolAmount: d.poolAmount,
                    isSpecialProvisionActive: active
                )
            )
        }
        return descending ? result.reversed() : result
    }
}

public struct SeedPayload: Codable, Sendable {
    public let updatedAt: String?
    public let source: String?
    public let count: Int?
    public let data: [DrawRecord]

    public init(updatedAt: String? = nil, source: String? = nil, count: Int? = nil, data: [DrawRecord]) {
        self.updatedAt = updatedAt
        self.source = source
        self.count = count ?? data.count
        self.data = data
    }
}
