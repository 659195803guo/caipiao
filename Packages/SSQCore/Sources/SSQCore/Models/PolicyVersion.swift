import Foundation

/// 样本外（OOS）评估指标快照
public struct OOSMetrics: Codable, Sendable, Equatable {
    public let evaluatedDraws: Int
    public let redSetCrossEntropy: Double
    public let redBrier: Double
    public let blueLogLoss: Double
    public let blueBrier: Double
    public let llssRedBps: Double
    public let llssBlueBps: Double
    public let bssRed: Double
    public let bssBlue: Double
    public let top10RedHitAvg: Double
    public let blueECE: Double
    public let sumBias: Double
    public let sumRMSE: Double
    public let dmRedT: Double
    public let dmBlueT: Double

    public static let zero = OOSMetrics(
        evaluatedDraws: 0,
        redSetCrossEntropy: log(33.0),
        redBrier: 18.0 / 121.0,
        blueLogLoss: log(16.0),
        blueBrier: 15.0 / 16.0,
        llssRedBps: 0.0,
        llssBlueBps: 0.0,
        bssRed: 0.0,
        bssBlue: 0.0,
        top10RedHitAvg: 60.0 / 33.0,
        blueECE: 0.0,
        sumBias: 0.0,
        sumRMSE: 21.42,
        dmRedT: 0.0,
        dmBlueT: 0.0
    )
}

/// 不可变策略版本快照，支持演进审计与一键/自动熔断回滚
public struct PolicyVersion: Codable, Sendable, Equatable, Identifiable {
    public let id: UUID
    public let versionTag: String
    public let createdAt: Date
    /// [UniformAnchor, ColdDeviation, OmissionQuantile, EWMADirichlet, Markov, FDRCooccurrence]
    public let redWeights: [Double]
    /// [UniformAnchor, ColdDeviation, OmissionQuantile, EWMADirichlet, FullHistoryDirichlet]
    public let blueWeights: [Double]
    public let antiCrowdingFloor: Double
    public let oosMetrics: OOSMetrics
    public let consecutiveDegradedMonths: Int
    public let note: String

    public init(
        id: UUID = UUID(),
        versionTag: String,
        createdAt: Date = Date(),
        redWeights: [Double],
        blueWeights: [Double],
        antiCrowdingFloor: Double = 0.80,
        oosMetrics: OOSMetrics = .zero,
        consecutiveDegradedMonths: Int = 0,
        note: String = ""
    ) {
        self.id = id
        self.versionTag = versionTag
        self.createdAt = createdAt
        self.redWeights = redWeights
        self.blueWeights = blueWeights
        self.antiCrowdingFloor = antiCrowdingFloor
        self.oosMetrics = oosMetrics
        self.consecutiveDegradedMonths = consecutiveDegradedMonths
        self.note = note
    }

    public static let defaultRedPrior: [Double] = [0.30, 0.14, 0.14, 0.14, 0.14, 0.14]
    public static let defaultBluePrior: [Double] = [0.36, 0.16, 0.16, 0.16, 0.16]

    public static let initial = PolicyVersion(
        versionTag: "v1.0",
        redWeights: defaultRedPrior,
        blueWeights: defaultBluePrior,
        antiCrowdingFloor: 0.80,
        oosMetrics: .zero,
        consecutiveDegradedMonths: 0,
        note: "初始安全先验（显式均匀锚点 + 多因子均衡配置）"
    )
}
