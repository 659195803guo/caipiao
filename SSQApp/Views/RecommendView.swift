import SwiftUI
import SSQCore
#if canImport(UIKit)
import UIKit
#endif

/// Tab 1：推荐页（曜石黑总览卡 + 2×2 Bento 摘要 + 胶囊风格筛选 + 撕票缺口票根列表）
public struct RecommendView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.colorScheme) private var scheme
    @Environment(\.openURL) private var openURL
    @State private var showUserGuide = false
    public var onOpenInspector: () -> Void

    public init(onOpenInspector: @escaping () -> Void) {
        self.onOpenInspector = onOpenInspector
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                headerBar
                if let update = appState.availableUpdate, !appState.updateBannerDismissed {
                    updateBanner(update)
                }
                obsidianHeroCard
                bentoOverviewGrid
                styleSelectorRow
                ticketRecommendationList
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 100)
        }
        .scrollIndicators(.hidden)
        .sheet(isPresented: $showUserGuide) {
            UserGuideView()
        }
    }

    private var headerBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("SSQ QUANT")
                    .font(.caption.weight(.bold))
                    .tracking(1.4)
                    .foregroundStyle(AppTheme.textSecondary(scheme))
                Text("第 \(appState.nextExpectedIssue) 期定量推荐")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
            }
            Spacer()
            HStack(spacing: 8) {
                Button {
                    Haptics.light()
                    showUserGuide = true
                } label: {
                    Image(systemName: "questionmark.circle")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary(scheme))
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(AppTheme.card(scheme)))
                        .overlay(Circle().strokeBorder(AppTheme.border(scheme), lineWidth: 1))
                }
                .accessibilityLabel("使用说明")

                Button {
                    Haptics.light()
                    onOpenInspector()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "viewfinder")
                            .font(.caption.weight(.bold))
                        Text("体检")
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(AppTheme.textPrimary(scheme))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(AppTheme.card(scheme)))
                    .overlay(Capsule().strokeBorder(AppTheme.border(scheme), lineWidth: 1))
                }
            }
        }
    }

    private func updateBanner(_ update: AppUpdateInfo) -> some View {
        HStack(spacing: 10) {
            Circle()
                .fill(AppTheme.emerald)
                .frame(width: 8, height: 8)
            VStack(alignment: .leading, spacing: 2) {
                Text("发现新版本 v\(update.version) (Build \(update.buildVersion))")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
                Text(update.changelog)
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary(scheme))
                    .lineLimit(1)
            }
            Spacer()
            Button("一键更新") {
                Haptics.medium()
                if let url = AppUpdateService.altStoreInstallURL(
                    for: update.downloadURL,
                    mirrorPrefix: appState.config.updateMirrorPrefix
                ) {
                    openURL(url)
                }
            }
            .font(.caption2.weight(.bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Capsule().fill(AppTheme.emerald))

            Button {
                appState.updateBannerDismissed = true
            } label: {
                Image(systemName: "xmark")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(AppTheme.textSecondary(scheme))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(AppTheme.emeraldSoft)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(AppTheme.emerald.opacity(0.35), lineWidth: 1)
                )
        )
    }

    private var obsidianHeroCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                if let latest = appState.latestDraw {
                    Text("最新开奖 · 第 \(latest.issue) 期")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.75))
                } else {
                    Text("等待数据同步")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.7))
                }
                Spacer()
                Text(appState.isSpecialProvisionActive ? "2026 福运奖开启" : "常态奖池模式")
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(
                        Capsule().fill(
                            appState.isSpecialProvisionActive
                                ? AppTheme.emerald.opacity(0.24)
                                : Color.white.opacity(0.12)
                        )
                    )
                    .foregroundStyle(appState.isSpecialProvisionActive ? AppTheme.emerald : .white.opacity(0.85))
            }

            if let latest = appState.latestDraw {
                HStack(spacing: 8) {
                    ForEach(latest.reds, id: \.self) { num in
                        LotteryBallView(number: num, kind: .red, size: .medium)
                    }
                    Text("+")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white.opacity(0.4))
                    LotteryBallView(number: latest.blue, kind: .blue, size: .medium)
                }

                HStack {
                    Text(latest.date.isEmpty ? "已校验历史 \(appState.draws.count) 期" : "\(latest.date) · 共 \(appState.draws.count) 期")
                        .font(.caption2)
                        .monoNumeric()
                        .foregroundStyle(.white.opacity(0.6))
                    Spacer()
                    if let pool = latest.poolAmount {
                        Text(String(format: "奖池 %.2f 亿", pool / 1e8))
                            .font(.caption2.weight(.semibold))
                            .monoNumeric()
                            .foregroundStyle(.white.opacity(0.82))
                    }
                }
            }
        }
        .bentoCard(hero: true, padding: 18)
    }

    private var bentoOverviewGrid: some View {
        let audit = appState.auditReport
        let topTickets = appState.recommendations[appState.selectedStyle] ?? []
        let bestEV = topTickets.first?.antiCrowdingScore ?? 0
        let evSim = AntiCrowdingEV.simulateAfterTaxEV(
            antiCrowdingScore: bestEV,
            poolAmountYuan: appState.latestDraw?.poolAmount ?? 1_200_000_000,
            isSpecialProvisionActive: appState.isSpecialProvisionActive
        )

        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            bentoStatTile(
                title: "随机性审计",
                value: audit?.isOverallRandomConsistent == true ? "纯随机吻合" : "含波动信号",
                detail: String(format: "红 χ² p=%.2f · FDR %d对", audit?.pChi2Red ?? 1.0, audit?.fdrSignificantCount ?? 0),
                accent: audit?.isOverallRandomConsistent == true ? AppTheme.emerald : AppTheme.amber
            )
            bentoStatTile(
                title: "当前策略版本",
                value: appState.activePolicy.versionTag,
                detail: String(format: "均匀锚 %.0f%% · 保底 %.2f", appState.activePolicy.redWeights.first.map { $0 * 100 } ?? 30, appState.activePolicy.antiCrowdingFloor),
                accent: AppTheme.textPrimary(scheme)
            )
            bentoStatTile(
                title: "反拥挤 EV 溢价",
                value: String(format: "%+.1f%%", evSim.relativeEdgeVsRandomPct),
                detail: String(format: "税后均值 ¥%.2f / 2元", evSim.totalAfterTaxEV),
                accent: AppTheme.emerald
            )
            bentoStatTile(
                title: "统计底座",
                value: "\(appState.draws.count) 期",
                detail: "33红/16蓝离线全量",
                accent: AppTheme.textPrimary(scheme)
            )
        }
    }

    private func bentoStatTile(title: String, value: String, detail: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption2.weight(.medium))
                .foregroundStyle(AppTheme.textSecondary(scheme))
            Text(value)
                .font(.headline.weight(.bold))
                .monoNumeric()
                .foregroundStyle(accent)
                .lineLimit(1)
            Text(detail)
                .font(.caption2)
                .monoNumeric()
                .foregroundStyle(AppTheme.textSecondary(scheme))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bentoCard(padding: 14)
    }

    private var styleSelectorRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("推荐流派")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
                Spacer()
                Button {
                    Haptics.medium()
                    appState.regenerateStyle(appState.selectedStyle)
                } label: {
                    Label("重新采样", systemImage: "dice")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(RecommendationStyle.allCases) { style in
                        let selected = appState.selectedStyle == style
                        Button {
                            Haptics.selection()
                            appState.selectedStyle = style
                        } label: {
                            Text(style.shortTitle)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(selected ? AppTheme.primaryCTAForeground(scheme) : AppTheme.textSecondary(scheme))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 9)
                                .background(
                                    Capsule()
                                        .fill(selected ? AppTheme.primaryCTA(scheme) : AppTheme.card(scheme))
                                )
                                .overlay(
                                    Capsule()
                                        .strokeBorder(AppTheme.border(scheme), lineWidth: selected ? 0 : 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Text(appState.selectedStyle.subtitle)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary(scheme))
        }
    }

    private var ticketRecommendationList: some View {
        let tickets = appState.recommendations[appState.selectedStyle] ?? []
        return VStack(spacing: 12) {
            if appState.selectedStyle == .classicCold {
                HStack(spacing: 8) {
                    Image(systemName: "info.circle.fill")
                        .foregroundStyle(AppTheme.amber)
                    Text("无记忆性提示：历史长遗漏不代表下期必然回补，单注头奖概率恒为 1/17,721,088。")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .bentoCard(padding: 12)
            }

            ForEach(Array(tickets.enumerated()), id: \.element.id) { idx, ticket in
                PerforatedTicketContainer(notchYFraction: 0.60) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("方案 #\(idx + 1) · \(ticket.style.shortTitle)")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(AppTheme.textPrimary(scheme))
                            Spacer()
                            Text(String(format: "反拥挤 %.0f 分", ticket.antiCrowdingScore))
                                .font(.caption2.weight(.bold))
                                .monoNumeric()
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(AppTheme.emeraldSoft))
                                .foregroundStyle(AppTheme.emerald)
                        }

                        HStack(spacing: 6) {
                            ForEach(ticket.reds, id: \.self) { num in
                                LotteryBallView(number: num, kind: .red, size: .medium)
                            }
                            Spacer(minLength: 2)
                            LotteryBallView(number: ticket.blue, kind: .blue, size: .medium)
                        }

                        Text(ticket.summaryReason)
                            .font(.caption2)
                            .monoNumeric()
                            .foregroundStyle(AppTheme.textSecondary(scheme))
                    }
                } bottomContent: {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("结构 \(String(format: "%.2f", ticket.structureScore))")
                                .font(.caption2.weight(.medium))
                                .monoNumeric()
                                .foregroundStyle(AppTheme.textSecondary(scheme))
                            Text("AC \(ticket.macroMetrics.ac) · 和值 \(ticket.macroMetrics.sum)")
                                .font(.caption2)
                                .monoNumeric()
                                .foregroundStyle(AppTheme.textSecondary(scheme))
                        }

                        Spacer()

                        Button {
                            Haptics.light()
                            #if canImport(UIKit)
                            UIPasteboard.general.string = ticket.formattedString
                            #endif
                            appState.showToast("已复制：\(ticket.formattedString)")
                        } label: {
                            Text("复制")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(AppTheme.textPrimary(scheme))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(Capsule().fill(AppTheme.cardElevated(scheme)))
                        }
                        .buttonStyle(.plain)

                        Button {
                            appState.saveTicket(
                                reds: ticket.reds,
                                blue: ticket.blue,
                                style: ticket.style,
                                isPurchased: false,
                                source: .recommended,
                                antiCrowdingScoreAtEntry: ticket.antiCrowdingScore,
                                structureScoreAtEntry: ticket.structureScore
                            )
                        } label: {
                            Text("入本")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(AppTheme.primaryCTAForeground(scheme))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(Capsule().fill(AppTheme.primaryCTA(scheme)))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}
