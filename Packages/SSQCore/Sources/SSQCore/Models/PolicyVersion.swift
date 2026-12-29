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

/// 不可变策略版本快照，支持演进审计与一键/自动熔断回滚（V2：8红/6蓝专家 + 三柱权重 + 兼容旧版 6红/5蓝）
public struct PolicyVersion: Codable, Sendable, Equatable, Identifiable {
    public let id: UUID
    public let versionTag: String
    public let createdAt: Date
    /// [UniformAnchor, MultiScaleBayes, SurvivalHazard, GlobalReversion, Markov, FDRCooccurrence, SpectralAutocorr, ResidueMomentum]
    public let redWeights: [Double]
    /// [UniformAnchor, MultiScaleBayes, SurvivalHazard, GlobalReversion, Markov, SpectralAutocorr]
    public let blueWeights: [Double]
    public let antiCrowdingFloor: Double
    public let pillarWeights: PillarWeights
    public let activeShadowArm: ShadowArmID
    public let temperatureScale: Double
    public let oosMetrics: OOSMetrics
    public let consecutiveDegradedMonths: Int
    public let note: String

    private enum CodingKeys: String, CodingKey {
        case id
        case versionTag
        case createdAt
        case redWeights
        case blueWeights
        case antiCrowdingFloor
        case pillarWeights
        case activeShadowArm
        case temperatureScale
        case oosMetrics
        case consecutiveDegradedMonths
        case note
    }

    public init(
        id: UUID = UUID(),
        versionTag: String,
        createdAt: Date = Date(),
        redWeights: [Double],
        blueWeights: [Double],
        antiCrowdingFloor: Double = 0.80,
        pillarWeights: PillarWeights = .defaultBalanced,
        activeShadowArm: ShadowArmID = .triPillarBalanced,
        temperatureScale: Double = 1.0,
        oosMetrics: OOSMetrics = .zero,
        consecutiveDegradedMonths: Int = 0,
        note: String = ""
    ) {
        self.id = id
        self.versionTag = versionTag
        self.createdAt = createdAt
        self.redWeights = Self.migrateRedWeights(redWeights)
        self.blueWeights = Self.migrateBlueWeights(blueWeights)
        self.antiCrowdingFloor = antiCrowdingFloor
        self.pillarWeights = pillarWeights
        self.activeShadowArm = activeShadowArm
        self.temperatureScale = max(0.5, min(10.0, temperatureScale))
        self.oosMetrics = oosMetrics
        self.consecutiveDegradedMonths = consecutiveDegradedMonths
        self.note = note
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        self.versionTag = try c.decodeIfPresent(String.self, forKey: .versionTag) ?? "v1.0"
        self.createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        let rawRed = try c.decodeIfPresent([Double].self, forKey: .redWeights) ?? Self.defaultRedPrior
        let rawBlue = try c.decodeIfPresent([Double].self, forKey: .blueWeights) ?? Self.defaultBluePrior
        self.redWeights = Self.migrateRedWeights(rawRed)
        self.blueWeights = Self.migrateBlueWeights(rawBlue)
        self.antiCrowdingFloor = try c.decodeIfPresent(Double.self, forKey: .antiCrowdingFloor) ?? 0.80
        self.pillarWeights = try c.decodeIfPresent(PillarWeights.self, forKey: .pillarWeights) ?? .defaultBalanced
        self.activeShadowArm = try c.decodeIfPresent(ShadowArmID.self, forKey: .activeShadowArm) ?? .triPillarBalanced
        self.temperatureScale = max(0.5, min(10.0, try c.decodeIfPresent(Double.self, forKey: .temperatureScale) ?? 1.0))
        self.oosMetrics = try c.decodeIfPresent(OOSMetrics.self, forKey: .oosMetrics) ?? .zero
        self.consecutiveDegradedMonths = try c.decodeIfPresent(Int.self, forKey: .consecutiveDegradedMonths) ?? 0
        self.note = try c.decodeIfPresent(String.self, forKey: .note) ?? ""
    }

    /// 兼容旧版 6 维红球权重平滑升级为 V2 8 维权重
    public static func migrateRedWeights(_ raw: [Double]) -> [Double] {
        let vec: [Double]
        if raw.count == 8 {
            vec = raw.map { max(0.0, $0) }
        } else if raw.count == 6 {
            // old: [Uniform, Cold, Omission, EWMA, Markov, FDRCooc]
            // new: [Uniform, MultiScaleBayes, SurvivalHazard, GlobalReversion, Markov, FDRCooc, Spectral, Residue]
            vec = [
                max(0.0, raw[0]),
                max(0.0, raw[3]),
                max(0.0, raw[2]),
                max(0.0, raw[1]),
                max(0.0, raw[4]),
                max(0.0, raw[5]),
                0.08,
                0.08
            ]
        } else {
            vec = defaultRedPrior
        }
        let s = vec.reduce(0.0, +)
        return s > 1e-12 ? vec.map { $0 / s } : defaultRedPrior
    }

    /// 兼容旧版 5 维蓝球权重平滑升级为 V2 6 维权重
    public static func migrateBlueWeights(_ raw: [Double]) -> [Double] {
        let vec: [Double]
        if raw.count == 6 {
            vec = raw.map { max(0.0, $0) }
        } else if raw.count == 5 {
            // old: [Uniform, Cold, Omission, EWMA, FullDirichlet]
            // new: [Uniform, MultiScaleBayes, SurvivalHazard, GlobalReversion, Markov, Spectral]
            vec = [
                max(0.0, raw[0]),
                max(0.0, (raw[3] + raw[4]) * 0.5),
                max(0.0, raw[2]),
                max(0.0, raw[1]),
                0.10,
                0.10
            ]
        } else {
            vec = defaultBluePrior
        }
        let s = vec.reduce(0.0, +)
        return s > 1e-12 ? vec.map { $0 / s } : defaultBluePrior
    }

    public static let defaultRedPrior: [Double] = [0.30, 0.12, 0.12, 0.10, 0.10, 0.08, 0.09, 0.09]
    public static let defaultBluePrior: [Double] = [0.35, 0.15, 0.14, 0.12, 0.12, 0.12]

    public static let initial = PolicyVersion(
        versionTag: "v1.0",
        redWeights: defaultRedPrior,
        blueWeights: defaultBluePrior,
        antiCrowdingFloor: 0.80,
        pillarWeights: .defaultBalanced,
        activeShadowArm: .triPillarBalanced,
        temperatureScale: 1.0,
        oosMetrics: .zero,
        consecutiveDegradedMonths: 0,
        note: "V2 全局最优初始先验（8红/6蓝专家 + 均匀锚点防过拟合）"
    )
}
