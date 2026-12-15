import SwiftUI

public enum BallSize {
    case micro, small, medium, large

    var diameter: CGFloat {
        switch self {
        case .micro: return 24
        case .small: return 32
        case .medium: return 38
        case .large: return 44
        }
    }

    var fontSize: CGFloat {
        switch self {
        case .micro: return 11
        case .small: return 13
        case .medium: return 15
        case .large: return 17
        }
    }
}

public enum BallColorKind {
    case red, blue
}

/// 3D 径向高光立体双色球（支持命中光环与点选交互态）
public struct LotteryBallView: View {
    public let number: UInt8
    public let kind: BallColorKind
    public var size: BallSize = .medium
    public var isSelected: Bool = true
    public var isHighlightedHit: Bool = false
    public var isDimmed: Bool = false

    @Environment(\.colorScheme) private var scheme

    public init(
        number: UInt8,
        kind: BallColorKind,
        size: BallSize = .medium,
        isSelected: Bool = true,
        isHighlightedHit: Bool = false,
        isDimmed: Bool = false
    ) {
        self.number = number
        self.kind = kind
        self.size = size
        self.isSelected = isSelected
        self.isHighlightedHit = isHighlightedHit
        self.isDimmed = isDimmed
    }

    public var body: some View {
        let label = String(format: "%02d", number)
        ZStack {
            if isSelected {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: kind == .red
                                ? [AppTheme.redBallTop, AppTheme.redBallMid, AppTheme.redBallDeep]
                                : [AppTheme.blueBallTop, AppTheme.blueBallMid, AppTheme.blueBallDeep],
                            center: .init(x: 0.32, y: 0.28),
                            startRadius: 1,
                            endRadius: size.diameter * 0.72
                        )
                    )
                    .shadow(
                        color: (kind == .red ? AppTheme.redBallMid : AppTheme.blueBallMid)
                            .opacity(isDimmed ? 0.08 : 0.35),
                        radius: size == .micro ? 2 : 6,
                        x: 0,
                        y: size == .micro ? 1 : 3
                    )

                // 顶部微妙镜面高光
                Circle()
                    .strokeBorder(Color.white.opacity(0.28), lineWidth: 0.7)
            } else {
                Circle()
                    .fill(AppTheme.cardElevated(scheme))
                    .overlay(
                        Circle()
                            .strokeBorder(AppTheme.border(scheme), lineWidth: 1)
                    )
            }

            Text(label)
                .font(.system(size: size.fontSize, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(isSelected ? Color.white : AppTheme.textSecondary(scheme))
        }
        .frame(width: size.diameter, height: size.diameter)
        .overlay {
            if isHighlightedHit {
                Circle()
                    .strokeBorder(AppTheme.emerald, lineWidth: 2.5)
                    .padding(-3)
            }
        }
        .opacity(isDimmed ? 0.38 : 1.0)
    }
}
