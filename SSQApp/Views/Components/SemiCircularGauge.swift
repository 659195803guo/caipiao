import SwiftUI

/// 参考图 7：半圆弧形进度仪表盘（用于 AntiCrowdingScore 0-100 与月度健康度）
public struct SemiCircularGauge: View {
    public let value: Double // 0...100
    public let title: String
    public let subtitle: String
    public var accentColor: Color = AppTheme.emerald

    @Environment(\.colorScheme) private var scheme

    public init(
        value: Double,
        title: String,
        subtitle: String,
        accentColor: Color = AppTheme.emerald
    ) {
        self.value = max(0, min(100, value))
        self.title = title
        self.subtitle = subtitle
        self.accentColor = accentColor
    }

    public var body: some View {
        let progress = value / 100.0
        ZStack {
            // 背景轨道弧线（210° 敞口半圆）
            Circle()
                .trim(from: 0.0, to: 0.58)
                .stroke(
                    AppTheme.border(scheme),
                    style: StrokeStyle(lineWidth: 16, lineCap: .round)
                )
                .rotationEffect(.degrees(165.6))

            // 前景进度弧线
            Circle()
                .trim(from: 0.0, to: 0.58 * progress)
                .stroke(
                    accentColor,
                    style: StrokeStyle(lineWidth: 16, lineCap: .round)
                )
                .rotationEffect(.degrees(165.6))
                .animation(.spring(response: 0.5, dampingFraction: 0.8), value: value)

            VStack(spacing: 4) {
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.textSecondary(scheme))
                Text(String(format: "%.0f", value))
                    .font(.system(size: 42, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.textPrimary(scheme))
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary(scheme))
            }
            .offset(y: 12)
        }
        .frame(height: 175)
        .padding(.horizontal, 24)
    }
}
