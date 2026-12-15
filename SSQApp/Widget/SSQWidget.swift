import SwiftUI
import WidgetKit
import SSQCore

struct SSQEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSharedSnapshot?
}

struct SSQProvider: TimelineProvider {
    func placeholder(in context: Context) -> SSQEntry {
        SSQEntry(date: Date(), snapshot: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (SSQEntry) -> Void) {
        completion(SSQEntry(date: Date(), snapshot: readSharedSnapshot()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SSQEntry>) -> Void) {
        let entry = SSQEntry(date: Date(), snapshot: readSharedSnapshot())
        let nextUpdate = Calendar.current.date(byAdding: .hour, value: 4, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }

    private func readSharedSnapshot() -> WidgetSharedSnapshot? {
        let appGroupID = "group.com.personal.ssqquant"
        guard let url = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupID)?
            .appendingPathComponent("widget_snapshot.json"),
              let data = try? Data(contentsOf: url) else {
            return nil
        }
        return try? JSONDecoder().decode(WidgetSharedSnapshot.self, from: data)
    }
}

struct WidgetSharedSnapshot: Codable {
    let updatedAt: Date
    let latestDraw: DrawRecord?
    let nextIssue: String
    let topRecommended: RecommendedTicket?
    let totalDrawsCount: Int
    let activePolicyVersion: String
}

struct SSQWidgetEntryView: View {
    var entry: SSQProvider.Entry
    @Environment(\.widgetFamily) var family

    var body: some View {
        let snap = entry.snapshot
        ZStack {
            ContainerRelativeShape()
                .fill(AppTheme.obsidian)

            if family == .systemSmall {
                smallView(snap)
            } else {
                mediumView(snap)
            }
        }
    }

    private func smallView(_ snap: WidgetSharedSnapshot?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("第 \(snap?.nextIssue ?? "下") 期")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white.opacity(0.75))
                Spacer()
                Text(snap?.activePolicyVersion ?? "v1.0")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(AppTheme.emerald)
            }

            if let rec = snap?.topRecommended {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 4), spacing: 4) {
                    ForEach(rec.reds, id: \.self) { r in
                        smallBall(r, isRed: true)
                    }
                    smallBall(rec.blue, isRed: false)
                }
                Spacer(minLength: 0)
                Text("反拥挤 \(Int(rec.antiCrowdingScore.rounded())) 分")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.emerald)
            } else {
                Spacer()
                Text("打开 App 同步数据")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
        .padding(14)
    }

    private func mediumView(_ snap: WidgetSharedSnapshot?) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("SSQ QUANT · \(snap?.totalDrawsCount ?? 3540) 期")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white.opacity(0.72))
                Spacer()
                if snap?.latestDraw?.isSpecialProvisionActive == true {
                    Text("2026 福运奖开启")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(AppTheme.emerald)
                }
            }

            if let latest = snap?.latestDraw {
                HStack(spacing: 5) {
                    Text("最新 \(latest.issue)")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.6))
                        .frame(width: 68, alignment: .leading)
                    ForEach(latest.reds, id: \.self) { r in smallBall(r, isRed: true) }
                    smallBall(latest.blue, isRed: false)
                }
            }

            if let rec = snap?.topRecommended {
                HStack(spacing: 5) {
                    Text("推荐 \(snap?.nextIssue ?? "")")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(AppTheme.emerald)
                        .frame(width: 68, alignment: .leading)
                    ForEach(rec.reds, id: \.self) { r in smallBall(r, isRed: true) }
                    smallBall(rec.blue, isRed: false)
                }
            }
        }
        .padding(14)
    }

    private func smallBall(_ num: UInt8, isRed: Bool) -> some View {
        Text(String(format: "%02d", num))
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(.white)
            .frame(width: 24, height: 24)
            .background(Circle().fill(isRed ? AppTheme.redBallMid : AppTheme.blueBallMid))
    }
}

@main
struct SSQWidget: Widget {
    let kind: String = "SSQQuantWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SSQProvider()) { entry in
            SSQWidgetEntryView(entry: entry)
                .containerBackground(AppTheme.obsidian, for: .widget)
        }
        .configurationDisplayName("双色球定量推荐")
        .description("实时查看最新开奖、2026 福运奖状态与下期最优 6+1 推荐。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
