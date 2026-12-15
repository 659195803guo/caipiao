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

/// 选号推荐风格预设
public enum RecommendationStyle: String, Codable, Sendable, CaseIterable, Identifiable {
    case compositeOptimal
    case classicCold
    case balancedShape
    case antiCrowdingEV

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .compositeOptimal: return "综合多因子最优"
        case .classicCold: return "经典极冷回补"
        case .balancedShape: return "形态均衡典范"
        case .antiCrowdingEV: return "反大众高 EV"
        }
    }

    public var shortTitle: String {
        switch self {
        case .compositeOptimal: return "综合最优"
        case .classicCold: return "极冷回补"
        case .balancedShape: return "形态均衡"
        case .antiCrowdingEV: return "高 EV"
        }
    }

    public var subtitle: String {
        switch self {
        case .compositeOptimal: return "平衡在线校准概率、典型结构与反拥挤保底"
        case .classicCold: return "聚焦长遗漏与低频偏离（含无记忆性警示）"
        case .balancedShape: return "严格锚定 10 项宏观结构核心高密区"
        case .antiCrowdingEV: return "避开生日/幸运尾数/对称，提升税后期望奖金"
        }
    }

    public func weights(specialProvisionActive: Bool) -> StyleWeights {
        switch self {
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
