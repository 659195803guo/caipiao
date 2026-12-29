import Foundation

/// 显式隔离质数口径，严禁隐式混用
public enum PrimeConvention: String, Codable, Sendable, CaseIterable {
    /// 中彩网/国内走势图惯例：12 个质数（含 01）
    case lotteryIncludeOne
    /// 纯数论及行为经济学实证口径：11 个质数（不含 01）
    case mathematical

    /// 0-indexed bitmask (bits 0..32 -> balls 01..33)
    public var bitmask: UInt64 {
        switch self {
        case .lotteryIncludeOne:
            // 1,2,3,5,7,11,13,17,19,23,29,31 (0-based indices: 0,1,2,4,6,10,12,16,18,22,28,30)
            return 0x0_5045_1457
        case .mathematical:
            // 2,3,5,7,11,13,17,19,23,29,31 (0-based indices: 1,2,4,6,10,12,16,18,22,28,30)
            return 0x0_5045_1456
        }
    }
}

/// 选号推荐风格预设（V2 统一收敛至唯一全局最优解 `unifiedOptimal`；保留旧 4 枚举仅作历史数据无损反序列化）
public enum RecommendationStyle: String, Codable, Sendable, CaseIterable, Identifiable {
    case unifiedOptimal
    case compositeOptimal
    case classicCold
    case balancedShape
    case antiCrowdingEV

    public var id: String { rawValue }

    /// V2 界面唯一活跃策略
    public static let activeCases: [RecommendationStyle] = [.unifiedOptimal]

    /// 旧版 4 流派（仅用于历史快照/兼容测试）
    public static let legacyStyles: [RecommendationStyle] = [
        .compositeOptimal, .classicCold, .balancedShape, .antiCrowdingEV
    ]

    public var title: String {
        switch self {
        case .unifiedOptimal: return "全局最优解"
        case .compositeOptimal: return "综合多因子最优"
        case .classicCold: return "经典极冷回补"
        case .balancedShape: return "形态均衡典范"
        case .antiCrowdingEV: return "反大众高 EV"
        }
    }

    public var shortTitle: String {
        switch self {
        case .unifiedOptimal: return "全局最优"
        case .compositeOptimal: return "综合最优"
        case .classicCold: return "极冷回补"
        case .balancedShape: return "形态均衡"
        case .antiCrowdingEV: return "高 EV"
        }
    }

    public var subtitle: String {
        switch self {
        case .unifiedOptimal: return "全空间 1,772 万组合三柱无量纲精确最优解"
        case .compositeOptimal: return "平衡在线校准概率、典型结构与反拥挤保底"
        case .classicCold: return "聚焦长遗漏与低频偏离（含无记忆性警示）"
        case .balancedShape: return "严格锚定 10 项宏观结构核心高密区"
        case .antiCrowdingEV: return "避开生日/幸运尾数/对称，提升税后期望奖金"
        }
    }

    public func weights(specialProvisionActive: Bool) -> StyleWeights {
        switch self {
        case .unifiedOptimal:
            return StyleWeights(
                thetaFac: specialProvisionActive ? 0.30 : 0.35,
                thetaStr: specialProvisionActive ? 0.25 : 0.30,
                thetaEV: specialProvisionActive ? 0.45 : 0.35
            )
        case .compositeOptimal:
            // 2026 特别规定触发时（福运奖开启，二等奖独享80%浮动池）自动上调反拥挤权重至 1.10
            return StyleWeights(
                thetaFac: 1.00,
                thetaStr: 1.20,
                thetaEV: specialProvisionActive ? 1.10 : 0.80
            )
        case .classicCold:
            return StyleWeights(thetaFac: 1.20, thetaStr: 1.00, thetaEV: 0.60)
        case .balancedShape:
            return StyleWeights(thetaFac: 0.40, thetaStr: 2.50, thetaEV: 0.50)
        case .antiCrowdingEV:
            return StyleWeights(thetaFac: 0.25, thetaStr: 0.70, thetaEV: 2.80)
        }
    }
}

/// V2 三柱无量纲联合目标权重（概率统计集成 / 信息论典型集+马氏贴近 / 博弈论 2026 税后反拥挤 EV）
public struct PillarWeights: Codable, Sendable, Equatable {
    public var wProb: Double
    public var wStruct: Double
    public var wEV: Double

    public init(wProb: Double, wStruct: Double, wEV: Double) {
        let s = max(1e-12, wProb + wStruct + wEV)
        self.wProb = wProb / s
        self.wStruct = wStruct / s
        self.wEV = wEV / s
    }

    public static let defaultBalanced = PillarWeights(wProb: 0.35, wStruct: 0.30, wEV: 0.35)

    /// 2026 福运奖特别规定期（二等奖独享 80% 浮动池）自动适度提高博弈论反拥挤 EV 权重
    public func resolved(specialProvisionActive: Bool) -> PillarWeights {
        guard specialProvisionActive else { return self }
        if abs(wProb - 0.35) < 0.01 && abs(wStruct - 0.30) < 0.01 && abs(wEV - 0.35) < 0.01 {
            return PillarWeights(wProb: 0.30, wStruct: 0.25, wEV: 0.45)
        }
        return PillarWeights(wProb: wProb * 0.90, wStruct: wStruct * 0.88, wEV: wEV * 1.25)
    }
}

/// 后台模拟实验室：8 路正交影子挑战者配置
public enum ShadowArmID: String, Codable, Sendable, CaseIterable, Identifiable {
    case triPillarBalanced
    case bayesianFocus
    case markovSpectral
    case typicalityMahal
    case parimutuelMaxEV
    case uniformMinimaxEV
    case highShrinkageSafe
    case fastAdaptShortWindow

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .triPillarBalanced: return "三柱均衡基准"
        case .bayesianFocus: return "贝叶斯生存偏向"
        case .markovSpectral: return "马尔可夫频谱偏向"
        case .typicalityMahal: return "马氏典型集偏向"
        case .parimutuelMaxEV: return "博弈论极值 EV"
        case .uniformMinimaxEV: return "纯均匀高 EV 防线"
        case .highShrinkageSafe: return "高收缩抗噪稳健"
        case .fastAdaptShortWindow: return "短窗自适应追踪"
        }
    }

    public var shortTitle: String {
        switch self {
        case .triPillarBalanced: return "三柱均衡"
        case .bayesianFocus: return "贝叶斯生存"
        case .markovSpectral: return "马尔可夫频谱"
        case .typicalityMahal: return "马氏典型"
        case .parimutuelMaxEV: return "极值 EV"
        case .uniformMinimaxEV: return "均匀高 EV"
        case .highShrinkageSafe: return "高收缩稳健"
        case .fastAdaptShortWindow: return "短窗追踪"
        }
    }

    public var subtitle: String {
        switch self {
        case .triPillarBalanced: return "三柱等权平衡，官方默认主线"
        case .bayesianFocus: return "强化多尺度贝叶斯后验与生存遗漏风险"
        case .markovSpectral: return "强化马尔可夫转移、频谱与尾数模 3"
        case .typicalityMahal: return "聚焦 AEP 典型集与 11 维马氏近邻"
        case .parimutuelMaxEV: return "以 2026 税后反拥挤期望奖金最大化为核心"
        case .uniformMinimaxEV: return "纯粹均匀锚点 + 高 EV 防守黄金标尺"
        case .highShrinkageSafe: return "双倍温度平滑收缩，极端防过拟合"
        case .fastAdaptShortWindow: return "更敏感温度系数，追踪短期分布漂移"
        }
    }

    public func pillarWeights(specialProvisionActive: Bool) -> PillarWeights {
        let base: PillarWeights
        switch self {
        case .triPillarBalanced: base = PillarWeights(wProb: 0.35, wStruct: 0.30, wEV: 0.35)
        case .bayesianFocus: base = PillarWeights(wProb: 0.48, wStruct: 0.24, wEV: 0.28)
        case .markovSpectral: base = PillarWeights(wProb: 0.45, wStruct: 0.25, wEV: 0.30)
        case .typicalityMahal: base = PillarWeights(wProb: 0.25, wStruct: 0.50, wEV: 0.25)
        case .parimutuelMaxEV: base = PillarWeights(wProb: 0.20, wStruct: 0.25, wEV: 0.55)
        case .uniformMinimaxEV: base = PillarWeights(wProb: 0.05, wStruct: 0.35, wEV: 0.60)
        case .highShrinkageSafe: base = PillarWeights(wProb: 0.30, wStruct: 0.35, wEV: 0.35)
        case .fastAdaptShortWindow: base = PillarWeights(wProb: 0.42, wStruct: 0.28, wEV: 0.30)
        }
        return base.resolved(specialProvisionActive: specialProvisionActive)
    }

    public var temperatureMultiplier: Double {
        switch self {
        case .triPillarBalanced: return 1.00
        case .bayesianFocus: return 0.85
        case .markovSpectral: return 0.90
        case .typicalityMahal: return 1.10
        case .parimutuelMaxEV: return 1.15
        case .uniformMinimaxEV: return 3.00
        case .highShrinkageSafe: return 2.00
        case .fastAdaptShortWindow: return 0.80
        }
    }

    /// 针对 8 维红球专家权重的调整倍数（nil 表示保持策略权重不变）
    public var redWeightModifiers: [Double]? {
        switch self {
        case .bayesianFocus:
            return [0.90, 2.20, 1.90, 1.10, 0.70, 0.70, 0.60, 0.70]
        case .markovSpectral:
            return [0.90, 0.75, 0.75, 0.75, 2.00, 1.30, 2.00, 1.70]
        case .uniformMinimaxEV:
            return [1.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00]
        case .fastAdaptShortWindow:
            return [0.85, 1.60, 1.30, 0.70, 1.40, 1.00, 1.50, 1.40]
        default:
            return nil
        }
    }

    /// 针对 6 维蓝球专家权重的调整倍数（nil 表示保持策略权重不变）
    public var blueWeightModifiers: [Double]? {
        switch self {
        case .bayesianFocus:
            return [0.90, 2.20, 1.90, 1.10, 0.70, 0.60]
        case .markovSpectral:
            return [0.90, 0.75, 0.75, 0.75, 2.00, 2.00]
        case .uniformMinimaxEV:
            return [1.00, 0.00, 0.00, 0.00, 0.00, 0.00]
        case .fastAdaptShortWindow:
            return [0.85, 1.60, 1.30, 0.70, 1.50, 1.50]
        default:
            return nil
        }
    }

    public func effectiveRedWeights(from base: [Double]) -> [Double] {
        let migrated = PolicyVersion.migrateRedWeights(base)
        guard let mods = redWeightModifiers else { return migrated }
        var out = (0..<8).map { migrated[$0] * mods[$0] }
        let s = max(1e-12, out.reduce(0.0, +))
        out = out.map { $0 / s }
        return out
    }

    public func effectiveBlueWeights(from base: [Double]) -> [Double] {
        let migrated = PolicyVersion.migrateBlueWeights(base)
        guard let mods = blueWeightModifiers else { return migrated }
        var out = (0..<6).map { migrated[$0] * mods[$0] }
        let s = max(1e-12, out.reduce(0.0, +))
        out = out.map { $0 / s }
        return out
    }
}

public struct StyleWeights: Codable, Sendable, Equatable {
    public var thetaFac: Double
    public var thetaStr: Double
    public var thetaEV: Double

    public init(thetaFac: Double, thetaStr: Double, thetaEV: Double) {
        self.thetaFac = thetaFac
        self.thetaStr = thetaStr
        self.thetaEV = thetaEV
    }
}

/// 在线自进化权重学习算法选择
public enum OptimizationAlgorithm: String, Codable, Sendable, CaseIterable, Identifiable {
    case regularizedHedge
    case discountedTS

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .regularizedHedge: return "休眠专家正则化 Hedge (推荐)"
        case .discountedTS: return "遗忘型 Thompson 采样 (探索)"
        }
    }
}
