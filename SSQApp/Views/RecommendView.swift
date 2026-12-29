import SwiftUI
import SSQCore
#if canImport(UIKit)
import UIKit
#endif

/// Tab 1（V2 重构）：唯一确定性全局最优解 + 三柱无量纲推演 + 逐期自我复盘 + 后台模拟实验室状态
public struct RecommendView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.colorScheme) private var scheme
    @Environment(\.openURL) private var openURL

    @State private var showUserGuide = false
    @State private var showDeviationAnalysis = false
    @State private var showMathBreakdown = false
    @State private var purchaseConfirmTicket: RecommendedTicket?
    @State private var draftMultiplier: Int = 1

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
                optimalTicketHeroCard
                latestPostMortemCard
                shadowArenaStatusStrip
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 100)
        }
        .scrollIndicators(.hidden)
        .sheet(isPresented: $showUserGuide) {
            UserGuideView()
        }
        .sheet(isPresented: $showDeviationAnalysis) {
            DeviationAnalysisView()
        }
        .sheet(item: $purchaseConfirmTicket) { ticket in
            purchaseConfirmationSheet(for: ticket)
        }
    }

    // MARK: - 顶部标题栏

    private var headerBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("SSQ QUANT · V2")
                    .font(.caption.weight(.bold))
                    .tracking(1.4)
                    .foregroundStyle(AppTheme.textSecondary(scheme))
                Text("第 \(appState.nextExpectedIssue) 期全局最优解")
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

    // MARK: - SideStore / AltStore OTA 更新横幅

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
                let activeStore = AppUpdateService.resolvedStore(preferred: appState.config.preferredSideloadStore)
                if let url = AppUpdateService.installURL(
                    for: update.downloadURL,
                    mirrorPrefix: appState.config.updateMirrorPrefix,
                    store: activeStore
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

    // MARK: - 最新开奖与 2026 奖池 Hero 卡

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

    // MARK: - 核心主角卡：全空间 17,721,088 确定性全局唯一最优解

    @ViewBuilder
    private var optimalTicketHeroCard: some View {
        if let opt = appState.optimalResult {
            let ticket = opt.ticket
            let isBought = appState.isRecommendedTicketPurchased(ticket)
            let quickMults = [1, 2, 3, 5]

            PerforatedTicketContainer(notchYFraction: 0.67) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 6) {
                        HStack(spacing: 4) {
                            Image(systemName: "crown.fill")
                                .font(.caption2)
                            Text("全空间 17,721,088 精确最优 #1")
                                .font(.system(size: 10, weight: .bold))
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(AppTheme.emeraldSoft))
                        .foregroundStyle(AppTheme.emerald)

                        Spacer()

                        Text(String(format: "%.0fms · 确定性", opt.elapsedMs))
                            .font(.system(size: 10, weight: .semibold))
                            .monoNumeric()
                            .foregroundStyle(AppTheme.textSecondary(scheme))
                    }

                    // 唯一 1 注 6+1 大号球
                    HStack(spacing: 7) {
                        ForEach(ticket.reds, id: \.self) { num in
                            LotteryBallView(number: num, kind: .red, size: .large)
                        }
                        Spacer(minLength: 2)
                        LotteryBallView(number: ticket.blue, kind: .blue, size: .large)
                    }

                    // 三柱无量纲得分条（概率 / 典型集+马氏 / 博弈论 EV）
                    HStack(spacing: 8) {
                        pillarScoreTile(
                            title: "概率统计柱",
                            value: String(format: "Z %+.2f", opt.zProb),
                            weight: String(format: "权 %.0f%%", opt.pillarWeightsUsed.wProb * 100),
                            accent: AppTheme.blueBallMid
                        )
                        pillarScoreTile(
                            title: "典型集/马氏",
                            value: String(format: "距 %.2f", opt.mahalanobisDistance),
                            weight: String(format: "Z %+.2f", opt.zStruct),
                            accent: AppTheme.textPrimary(scheme)
                        )
                        pillarScoreTile(
                            title: "反拥挤 EV",
                            value: String(format: "%+.1f%%", opt.evEdgeVsRandomPct),
                            weight: String(format: "¥%.2f/注", opt.afterTaxEV),
                            accent: AppTheme.emerald
                        )
                    }

                    // 核心形态摘要
                    HStack {
                        Text("冠军配置：\(opt.activeArm.title) · 策略 \(appState.activePolicy.versionTag)")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(AppTheme.textSecondary(scheme))
                        Spacer()
                        Text(String(format: "反拥挤 %.0f 分", ticket.antiCrowdingScore))
                            .font(.system(size: 10, weight: .bold))
                            .monoNumeric()
                            .foregroundStyle(AppTheme.emerald)
                    }

                    // 可展开数学推演拆解
                    DisclosureGroup(isExpanded: $showMathBreakdown) {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(opt.reasoningPoints, id: \.self) { pt in
                                Text("• \(pt)")
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.textSecondary(scheme))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Divider().padding(.vertical, 2)
                            Text(String(
                                format: "和值 %d · AC %d · 跨度 %d · 奇偶 %@ · 大小 %@ · 三区 %@ · 剪枝 %d 组",
                                ticket.macroMetrics.sum,
                                ticket.macroMetrics.ac,
                                ticket.macroMetrics.span,
                                ticket.macroMetrics.oddEvenString,
                                ticket.macroMetrics.bigSmallString,
                                ticket.macroMetrics.zoneString,
                                opt.prunedRedTuples
                            ))
                            .font(.system(size: 10))
                            .monoNumeric()
                            .foregroundStyle(AppTheme.textSecondary(scheme))
                        }
                        .padding(.top, 8)
                    } label: {
                        Text("查看本期数学推演拆解")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary(scheme))
                    }
                    .tint(AppTheme.textSecondary(scheme))
                }
            } bottomContent: {
                VStack(spacing: 10) {
                    // 内置 1-99 倍快捷调整
                    HStack(spacing: 6) {
                        Text("倍数")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(AppTheme.textSecondary(scheme))
                        ForEach(quickMults, id: \.self) { m in
                            Button {
                                Haptics.selection()
                                draftMultiplier = m
                            } label: {
                                Text("\(m)x")
                                    .font(.caption2.weight(.bold))
                                    .monoNumeric()
                                    .foregroundStyle(draftMultiplier == m ? AppTheme.primaryCTAForeground(scheme) : AppTheme.textPrimary(scheme))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(draftMultiplier == m ? AppTheme.primaryCTA(scheme) : AppTheme.cardElevated(scheme)))
                            }
                            .buttonStyle(.plain)
                        }
                        Spacer()
                        Text("¥\(draftMultiplier * 2)")
                            .font(.caption.weight(.bold))
                            .monoNumeric()
                            .foregroundStyle(AppTheme.emerald)
                    }

                    HStack(spacing: 10) {
                        Button {
                            Haptics.light()
                            #if canImport(UIKit)
                            UIPasteboard.general.string = ticket.formattedString
                            #endif
                            appState.showToast("已复制：\(ticket.formattedString)")
                        } label: {
                            Text("复制号码")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(AppTheme.textPrimary(scheme))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Capsule().fill(AppTheme.cardElevated(scheme)))
                        }
                        .buttonStyle(.plain)

                        if isBought {
                            Text("本期已记实买")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(AppTheme.emerald)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Capsule().fill(AppTheme.emeraldSoft))
                        } else {
                            Button {
                                Haptics.medium()
                                purchaseConfirmTicket = ticket
                            } label: {
                                Text("我买了这注 (\(draftMultiplier)倍)")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(AppTheme.primaryCTAForeground(scheme))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(Capsule().fill(AppTheme.primaryCTA(scheme)))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        } else {
            VStack(spacing: 10) {
                ProgressView()
                Text("正在全空间 17,721,088 组中精确求解本期唯一最优解...")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary(scheme))
            }
            .frame(maxWidth: .infinity)
            .bentoCard(padding: 28)
        }
    }

    private func pillarScoreTile(title: String, value: String, weight: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(AppTheme.textSecondary(scheme))
                .lineLimit(1)
            Text(value)
                .font(.caption.weight(.bold))
                .monoNumeric()
                .foregroundStyle(accent)
                .lineLimit(1)
            Text(weight)
                .font(.system(size: 9))
                .monoNumeric()
                .foregroundStyle(AppTheme.textSecondary(scheme))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(9)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(AppTheme.cardElevated(scheme)))
    }

    // MARK: - 上期自我剖析与参数进化条

    private var latestPostMortemCard: some View {
        Button {
            Haptics.light()
            showDeviationAnalysis = true
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("上期自我复盘与在线迭代")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary(scheme))
                    Spacer()
                    Text("五维偏差审计")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(AppTheme.emerald)
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                }

                if let pm = appState.shadowArena.recentPostMortems.first {
                    HStack(spacing: 8) {
                        Text("第 \(pm.issue) 期")
                            .font(.caption2.weight(.bold))
                            .monoNumeric()
                            .foregroundStyle(AppTheme.textPrimary(scheme))
                        Text("命中 \(pm.redHits)+\(pm.blueHit ? 1 : 0)")
                            .font(.caption2.weight(.bold))
                            .monoNumeric()
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(pm.netPayoutYuan > 0 ? AppTheme.emeraldSoft : AppTheme.cardElevated(scheme)))
                            .foregroundStyle(pm.netPayoutYuan > 0 ? AppTheme.emerald : AppTheme.textSecondary(scheme))
                        Spacer()
                        Text(String(format: "W1 球距 %.2f · 胜随机 %.0f%%", pm.wasserstein1, pm.wassersteinBeatControlPct))
                            .font(.system(size: 10))
                            .monoNumeric()
                            .foregroundStyle(AppTheme.textSecondary(scheme))
                    }
                    Text("贡献最佳：\(pm.topHelpingExpert) · 冠军排名 #\(pm.championRankAmongArms)/8")
                        .font(.system(size: 10))
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                        .lineLimit(1)
                    Text(pm.weightAdjustmentNote)
                        .font(.system(size: 10))
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                        .lineLimit(1)
                } else {
                    Text("正在等待全量历史模拟预热或下一期开奖结算...")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .bentoCard(padding: 14)
        }
        .buttonStyle(.plain)
    }

    // MARK: - 后台模拟选号实验室实时状态条

    private var shadowArenaStatusStrip: some View {
        let arena = appState.shadowArena
        let audit = appState.auditReport
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                if appState.isRunningShadowArena {
                    ProgressView()
                        .scaleEffect(0.75)
                } else {
                    Circle()
                        .fill(arena.isWarmStartCompleted ? AppTheme.emerald : AppTheme.amber)
                        .frame(width: 8, height: 8)
                }
                VStack(alignment: .leading, spacing: 2) {
                    if appState.isRunningShadowArena {
                        Text(String(format: "后台全量因果模拟演练中… %.0f%%", appState.shadowArenaProgress * 100))
                            .font(.caption.weight(.bold))
                            .monoNumeric()
                            .foregroundStyle(AppTheme.textPrimary(scheme))
                    } else {
                        Text("后台模拟实验室 · 已回放 \(arena.warmStartDrawCount) 期 + 实盘 \(arena.liveSettledDraws) 期")
                            .font(.caption.weight(.bold))
                            .monoNumeric()
                            .foregroundStyle(AppTheme.textPrimary(scheme))
                    }
                    Text(String(
                        format: "8 路影子赛马 · 随机性 %@ (红 χ² p=%.2f)",
                        audit?.isOverallRandomConsistent == true ? "纯随机吻合" : "含波动",
                        audit?.pChi2Red ?? 1.0
                    ))
                    .font(.system(size: 10))
                    .monoNumeric()
                    .foregroundStyle(AppTheme.textSecondary(scheme))
                }
                Spacer()
            }

            if appState.isRunningShadowArena {
                ProgressView(value: appState.shadowArenaProgress)
                    .tint(AppTheme.emerald)
            }

            Text("数学诚实声明：物理摇奖单注头奖概率恒为 1/17,721,088；后台模拟仅使用真实历史因果回放与配对影子赛马，绝不以假随机数污染选球后验。")
                .font(.system(size: 10))
                .foregroundStyle(AppTheme.textSecondary(scheme))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bentoCard(padding: 13)
    }

    // MARK: - 确认实买 Sheet（含 1-99 倍 + 月预算与 2026 个税悬崖守卫）

    private func purchaseConfirmationSheet(for ticket: RecommendedTicket) -> some View {
        let guardEval = appState.evaluatePurchaseGuard(multiplier: draftMultiplier)
        let quickMults = [1, 2, 3, 5, 10]
        return NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("确认标记实买 · 第 \(appState.nextExpectedIssue) 期")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary(scheme))
                    Text(ticket.formattedString)
                        .font(.title3.weight(.bold))
                        .monoNumeric()
                        .foregroundStyle(AppTheme.textPrimary(scheme))
                    Text("标记实买后将立即冻结本期最优解、8 路影子挑战者与 32 注随机对照快照（SHA-256 防篡改），开奖后自动执行 6 维复盘与偏差审计。")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                }
                .bentoCard(padding: 14)

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("投注倍数")
                            .font(.subheadline.weight(.bold))
                        Spacer()
                        Text("投入 ¥\(draftMultiplier * 2)")
                            .font(.subheadline.weight(.bold))
                            .monoNumeric()
                            .foregroundStyle(AppTheme.emerald)
                    }

                    HStack(spacing: 8) {
                        ForEach(quickMults, id: \.self) { m in
                            Button {
                                Haptics.selection()
                                draftMultiplier = m
                            } label: {
                                Text("\(m)倍")
                                    .font(.caption.weight(.bold))
                                    .monoNumeric()
                                    .foregroundStyle(draftMultiplier == m ? AppTheme.primaryCTAForeground(scheme) : AppTheme.textPrimary(scheme))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(Capsule().fill(draftMultiplier == m ? AppTheme.primaryCTA(scheme) : AppTheme.cardElevated(scheme)))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Stepper("自定义倍数：\(draftMultiplier) 倍（1–99）", value: $draftMultiplier, in: 1...99)
                        .font(.caption.weight(.medium))
                        .monoNumeric()

                    ForEach(guardEval.warnings, id: \.self) { warn in
                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.caption)
                                .foregroundStyle(AppTheme.amber)
                            Text(warn)
                                .font(.caption2)
                                .foregroundStyle(AppTheme.textPrimary(scheme))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(AppTheme.amber.opacity(0.15)))
                    }
                }
                .bentoCard(padding: 14)

                Spacer()
            }
            .padding(16)
            .background(AppTheme.canvas(scheme).ignoresSafeArea())
            .navigationTitle("确认实买注单")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { purchaseConfirmTicket = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("确认实买") {
                        let res = appState.markRecommendedTicketPurchased(ticket, multiplier: draftMultiplier)
                        if res.allowed {
                            purchaseConfirmTicket = nil
                        }
                    }
                    .fontWeight(.bold)
                    .disabled(!guardEval.allowed)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
