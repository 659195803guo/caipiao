import SwiftUI
import WidgetKit
import AppIntents
import SSQCore

struct SSQEntry: TimelineEntry {
    let date: Date
    let data: SSQWidgetDisplayData
}

struct SSQProvider: TimelineProvider {
    func placeholder(in context: Context) -> SSQEntry {
        SSQEntry(date: Date(), data: WidgetDataEngine.fallbackDisplay)
    }

    func getSnapshot(in context: Context, completion: @escaping (SSQEntry) -> Void) {
        completion(SSQEntry(date: Date(), data: WidgetDataEngine.loadFastSnapshot()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SSQEntry>) -> Void) {
        Task {
            let latestData = await WidgetDataEngine.loadLatestForTimeline(forceNetworkAndShuffle: false)
            let entry = SSQEntry(date: Date(), data: latestData)
            let nextUpdate = Calendar.current.date(byAdding: .hour, value: 4, to: Date()) ?? Date()
            completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
        }
    }
}

private struct WidgetAdaptiveBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(
            colors: scheme == .dark
                ? [Color(hex: 0x1A1E24), Color(hex: 0x101215)]
                : [Color.white, Color(hex: 0xF4F6F9)],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

struct SSQWidgetEntryView: View {
    var entry: SSQProvider.Entry
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        if family == .systemSmall {
            smallView(entry.data)
        } else {
            mediumView(entry.data)
        }
    }

    // MARK: - 中号小组件：极简双行大立体球（最新开奖 + 下期最优推荐）

    private func mediumView(_ data: SSQWidgetDisplayData) -> some View {
        let latest = data.latestDraw ?? WidgetDataEngine.fallbackDisplay.latestDraw
        return VStack(alignment: .leading, spacing: 10) {
            // 第一行：最新开奖 6+1
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(AppTheme.redBallMid)
                        .frame(width: 5, height: 5)
                    Text("最新开奖")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                    Text(latest?.issue ?? "--")
                        .font(.caption2.weight(.bold))
                        .monoNumeric()
                        .foregroundStyle(AppTheme.textPrimary(scheme))
                    Spacer()
                }

                ballRow(
                    reds: latest?.reds ?? [7, 15, 17, 21, 27, 30],
                    blue: latest?.blue ?? 14,
                    diameter: 33,
                    fontSize: 13.5
                )
            }

            Rectangle()
                .fill(scheme == .dark ? Color.white.opacity(0.09) : Color(hex: 0xE5E7EB))
                .frame(height: 0.8)

            // 第二行：下期最优推荐 6+1 + 极简桌面直点刷新按钮
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(AppTheme.emerald)
                        .frame(width: 5, height: 5)
                    Text("下期推荐")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(AppTheme.emerald)
                    Text(data.nextIssue)
                        .font(.caption2.weight(.bold))
                        .monoNumeric()
                        .foregroundStyle(AppTheme.textPrimary(scheme))
                    Spacer()
                    refreshCircleButton
                }

                ballRow(
                    reds: data.recommendedReds,
                    blue: data.recommendedBlue,
                    diameter: 33,
                    fontSize: 13.5
                )
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
    }

    // MARK: - 小号小组件：聚焦下期推荐大立体球

    private func smallView(_ data: SSQWidgetDisplayData) -> some View {
        let topReds = Array(data.recommendedReds.prefix(4))
        let bottomReds = Array(data.recommendedReds.dropFirst(4))

        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 4) {
                Text("推荐 \(data.nextIssue)")
                    .font(.caption2.weight(.bold))
                    .monoNumeric()
                    .foregroundStyle(AppTheme.emerald)
                    .lineLimit(1)
                Spacer(minLength: 4)
                refreshCircleButton
            }

            Spacer(minLength: 6)

            VStack(spacing: 8) {
                HStack(spacing: 5) {
                    Spacer(minLength: 0)
                    ForEach(topReds, id: \.self) { num in
                        glossyBall(num, isRed: true, diameter: 29, fontSize: 12)
                    }
                    Spacer(minLength: 0)
                }

                HStack(spacing: 5) {
                    Spacer(minLength: 0)
                    ForEach(bottomReds, id: \.self) { num in
                        glossyBall(num, isRed: true, diameter: 29, fontSize: 12)
                    }
                    Rectangle()
                        .fill(scheme == .dark ? Color.white.opacity(0.14) : Color(hex: 0xD1D5DB))
                        .frame(width: 1, height: 14)
                        .padding(.horizontal, 1)
                    glossyBall(data.recommendedBlue, isRed: false, diameter: 29, fontSize: 12)
                    Spacer(minLength: 0)
                }
            }

            Spacer(minLength: 2)
        }
        .padding(14)
    }

    // MARK: - Shared 3D Visual Elements

    private var refreshCircleButton: some View {
        Button(intent: RefreshSSQWidgetIntent()) {
            Image(systemName: "arrow.triangle.2.circlepath")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(AppTheme.textSecondary(scheme))
                .frame(width: 22, height: 22)
                .background(Circle().fill(AppTheme.cardElevated(scheme)))
                .overlay(Circle().strokeBorder(AppTheme.border(scheme), lineWidth: 0.8))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("同步并切换下一注推荐")
    }

    private func ballRow(reds: [UInt8], blue: UInt8, diameter: CGFloat, fontSize: CGFloat) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(reds.enumerated()), id: \.offset) { idx, num in
                if idx > 0 {
                    Spacer(minLength: 2)
                }
                glossyBall(num, isRed: true, diameter: diameter, fontSize: fontSize)
            }
            Spacer(minLength: 4)
            Rectangle()
                .fill(scheme == .dark ? Color.white.opacity(0.14) : Color(hex: 0xD1D5DB))
                .frame(width: 1, height: diameter * 0.48)
            Spacer(minLength: 4)
            glossyBall(blue, isRed: false, diameter: diameter, fontSize: fontSize)
        }
    }

    private func glossyBall(_ num: UInt8, isRed: Bool, diameter: CGFloat, fontSize: CGFloat) -> some View {
        let label = String(format: "%02d", num)
        return ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: isRed
                            ? [AppTheme.redBallTop, AppTheme.redBallMid, AppTheme.redBallDeep]
                            : [AppTheme.blueBallTop, AppTheme.blueBallMid, AppTheme.blueBallDeep],
                        center: .init(x: 0.32, y: 0.28),
                        startRadius: 1,
                        endRadius: diameter * 0.72
                    )
                )
                .shadow(
                    color: (isRed ? AppTheme.redBallMid : AppTheme.blueBallMid)
                        .opacity(scheme == .dark ? 0.34 : 0.28),
                    radius: 3.5,
                    x: 0,
                    y: 2
                )

            Circle()
                .strokeBorder(Color.white.opacity(0.32), lineWidth: 0.7)

            Text(label)
                .font(.system(size: fontSize, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
        }
        .frame(width: diameter, height: diameter)
    }
}

@main
struct SSQWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetDataEngine.widgetKind, provider: SSQProvider()) { entry in
            SSQWidgetEntryView(entry: entry)
                .containerBackground(for: .widget) {
                    WidgetAdaptiveBackground()
                }
        }
        .contentMarginsDisabled()
        .configurationDisplayName("双色球定量推荐")
        .description("最新开奖 6+1 与下期最优推荐立体球一览，支持桌面一键刷新。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
