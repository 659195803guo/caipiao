import SwiftUI

/// 参考图 1：带垂直刻度线与触感反馈的精密滑尺
public struct TactileScrubberSlider: View {
    public let title: String
    public let valueLabel: String
    @Binding public var value: Double
    public let range: ClosedRange<Double>
    public let step: Double

    @Environment(\.colorScheme) private var scheme
    @State private var lastTickBucket: Int = -1

    public init(
        title: String,
        valueLabel: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double = 1.0
    ) {
        self.title = title
        self.valueLabel = valueLabel
        self._value = value
        self.range = range
        self.step = step
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.textSecondary(scheme))
                Spacer()
                Text(valueLabel)
                    .font(.caption.weight(.bold))
                    .monoNumeric()
                    .foregroundStyle(AppTheme.textPrimary(scheme))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(AppTheme.cardElevated(scheme)))
            }

            GeometryReader { geo in
                let width = max(1, geo.size.width)
                let fraction = (value - range.lowerBound) / max(1e-6, range.upperBound - range.lowerBound)
                let clampedX = max(10, min(width - 10, width * fraction))

                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(AppTheme.cardElevated(scheme))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(AppTheme.border(scheme), lineWidth: 0.8)
                        )

                    // 24 条精密刻度线
                    HStack(spacing: 0) {
                        ForEach(0..<24, id: \.self) { idx in
                            Rectangle()
                                .fill(AppTheme.textSecondary(scheme).opacity(idx % 4 == 0 ? 0.45 : 0.2))
                                .frame(width: 2, height: idx % 4 == 0 ? 14 : 9)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.horizontal, 8)

                    // 精密游标
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(AppTheme.textPrimary(scheme))
                        .frame(width: 5, height: 24)
                        .position(x: clampedX, y: 17)
                        .shadow(color: Color.black.opacity(0.2), radius: 3, y: 1)
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { gesture in
                            let ratio = max(0.0, min(1.0, gesture.location.x / width))
                            let raw = range.lowerBound + ratio * (range.upperBound - range.lowerBound)
                            let snapped = (raw / step).rounded() * step
                            let clamped = max(range.lowerBound, min(range.upperBound, snapped))
                            if clamped != value {
                                value = clamped
                                let bucket = Int((ratio * 24.0).rounded())
                                if bucket != lastTickBucket {
                                    lastTickBucket = bucket
                                    Haptics.selection()
                                }
                            }
                        }
                )
            }
            .frame(height: 34)
        }
    }
}
