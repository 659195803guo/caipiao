import SwiftUI
import SSQCore

/// 实盘购买概率归因、流派/策略对照与个人选号偏误研究面板
public struct PurchaseAnalyticsView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var showDeviationAnalysis = false

    public init() {}

    public var body: some View {
        let report = appState.purchaseAnalytics
        return NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    deviationEntryBanner
                    probabilitySummaryCard(report)
                    personalBiasCard(report.personalBias)
                    attributionCard(title: "分来源 / 流派实盘归因", buckets: report.bySourceOrStyle)
                    attributionCard(title: "分策略版本实盘归因", buckets: report.byPolicyVersion)
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 30)
            }
            .background(AppTheme.canvas(scheme).ignoresSafeArea())
            .navigationTitle("实盘概率与偏误研究")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
            .sheet(isPresented: $showDeviationAnalysis) {
                DeviationAnalysisView()
            }
        }
    }

    private var deviationEntryBanner: some View {
        Button {
            Haptics.light()
            showDeviationAnalysis = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "waveform.path.ecg.rectangle")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.emerald)
                VStack(alignment: .leading, spacing: 2) {
                    Text("五维偏差与闭环审计看板")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary(scheme))
                    Text("\(appState.tunerState.regimeState.rawValue) · 已结算 \(appState.tunerState.settledIssuesCount) 期（含机选对照）")
                        .font(.caption2)
                        .monoNumeric()
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary(scheme))
            }
            .bentoCard(padding: 14)
        }
        .buttonStyle(.plain)
    }

    private func probabilitySummaryCard(_ r: PurchaseAnalyticsReport) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("实盘 vs 理论概率检验")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                Spacer()
                Text("已验奖 \(r.verifiedPurchasedTickets)/\(r.totalPurchasedTickets) 单")
                    .font(.caption2.weight(.bold))
                    .monoNumeric()
                    .foregroundStyle(AppTheme.emerald)
            }

            HStack(spacing: 10) {
                heroStat(
                    "平均红球命中",
                    r.verifiedPurchasedTickets > 0 ? String(format: "%.2f 颗", r.avgRedHits) : "--",
                    String(format: "理论 %.2f · p=%.2f", r.expectedRedHits, r.redHitsPValue)
                )
                heroStat(
                    "蓝球命中率",
                    r.verifiedPurchasedTickets > 0 ? String(format: "%.1f%%", r.blueHitRate * 100.0) : "--",
                    String(format: "理论 6.3%% · p=%.2f", r.blueHitPValue)
                )
            }

            HStack(spacing: 10) {
                heroStat(
                    "实买总注数",
                    "\(r.totalPurchasedBets) 注",
                    String(format: "投入 ¥%.0f · 均反拥挤 %.0f", r.totalCost, r.avgAntiCrowdingScore)
                )
                heroStat(
                    "税后净盈亏",
                    String(format: "%@¥%.0f", r.netProfit >= 0 ? "+" : "-", abs(r.netProfit)),
                    String(format: "累计税后回款 ¥%.0f", r.totalNetWon)
                )
            }
        }
        .bentoCard(hero: true, padding: 16)
    }

    private func heroStat(_ title: String, _ value: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.65))
            Text(value)
                .font(.headline.weight(.bold))
                .monoNumeric()
                .foregroundStyle(.white)
            Text(detail)
                .font(.system(size: 10))
                .monoNumeric()
                .foregroundStyle(.white.opacity(0.7))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white.opacity(0.08)))
    }

    private func personalBiasCard(_ bias: PersonalBiasReport) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("个人选号偏误体检")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
                Spacer()
                if !bias.topTailDigits.isEmpty {
                    Text("高频尾: \(bias.topTailDigits.map(String.init).joined(separator: "/"))")
                        .font(.caption2.weight(.semibold))
                        .monoNumeric()
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                }
            }

            if bias.analyzedTicketCount > 0 {
                HStack(spacing: 10) {
                    biasPill("全生日号注比", String(format: "%.0f%%", bias.allBirthdayTicketRatio * 100.0), "随机基线 66.5%")
                    biasPill("低反拥挤(<50)", String(format: "%.0f%%", bias.lowAntiCrowdingRatio * 100.0), "历史原号撞 \(bias.historicalExactMatches) 次")
                }
            }

            ForEach(bias.adviceList, id: \.self) { tip in
                Text("• \(tip)")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary(scheme))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .bentoCard()
    }

    private func biasPill(_ title: String, _ val: String, _ sub: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary(scheme))
            Text(val)
                .font(.subheadline.weight(.bold))
                .monoNumeric()
                .foregroundStyle(AppTheme.textPrimary(scheme))
            Text(sub)
                .font(.system(size: 10))
                .monoNumeric()
                .foregroundStyle(AppTheme.textSecondary(scheme))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(AppTheme.cardElevated(scheme)))
    }

    private func attributionCard(title: String, buckets: [BucketAttribution]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(AppTheme.textPrimary(scheme))

            if buckets.isEmpty {
                Text("暂无已实买记录，录单或标记为实买后自动汇总对比。")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary(scheme))
            } else {
                ForEach(buckets) { b in
                    let net = b.totalNetWon - b.totalCost
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(b.label) · \(b.ticketCount)单 (\(b.totalBets)注)")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(AppTheme.textPrimary(scheme))
                            Text(String(format: "均红 %.2f · 蓝 %.0f%% · 反拥挤 %.0f分", b.avgRedHits, b.blueHitRate * 100.0, b.avgAntiCrowdingScore))
                                .font(.caption2)
                                .monoNumeric()
                                .foregroundStyle(AppTheme.textSecondary(scheme))
                        }
                        Spacer()
                        Text(String(format: "%@¥%.0f", net >= 0 ? "+" : "-", abs(net)))
                            .font(.caption.weight(.bold))
                            .monoNumeric()
                            .foregroundStyle(net >= 0 ? AppTheme.emerald : AppTheme.textSecondary(scheme))
                    }
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(AppTheme.cardElevated(scheme)))
                }
            }
        }
        .bentoCard()
    }
}
