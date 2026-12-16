import SwiftUI
import SSQCore

/// Tab 4：选号本 + 立体卡包理性账本 + 自动 2026 规则验奖
public struct TicketBookView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.colorScheme) private var scheme

    @State private var showBudgetEditor = false
    @State private var draftBudget: Double = 200.0
    @State private var showAddPurchase = false
    @State private var showAnalytics = false
    @State private var showDeviation = false

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                headerRow
                WalletLedgerHeader(summary: appState.ledgerSummary) {
                    draftBudget = appState.config.budgetConfig.monthlyLimitYuan
                    showBudgetEditor = true
                }

                if appState.visibleSavedTickets.isEmpty {
                    emptyCard
                } else {
                    ticketsSection
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 100)
        }
        .scrollIndicators(.hidden)
        .sheet(isPresented: $showBudgetEditor) {
            budgetSheet
        }
        .sheet(isPresented: $showAddPurchase) {
            AddPurchaseSheet()
        }
        .sheet(isPresented: $showAnalytics) {
            PurchaseAnalyticsView()
        }
        .sheet(isPresented: $showDeviation) {
            DeviationAnalysisView()
        }
    }

    private var headerRow: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("TICKET BOOK")
                    .font(.caption.weight(.bold))
                    .tracking(1.4)
                    .foregroundStyle(AppTheme.textSecondary(scheme))
                Text("选号本与理性账本")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
            }
            Spacer()
            HStack(spacing: 6) {
                Button {
                    Haptics.light()
                    showDeviation = true
                } label: {
                    Text("偏差")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary(scheme))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(AppTheme.card(scheme)))
                        .overlay(Capsule().strokeBorder(AppTheme.border(scheme), lineWidth: 1))
                }

                Button {
                    Haptics.light()
                    showAnalytics = true
                } label: {
                    Text("研究")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary(scheme))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(AppTheme.card(scheme)))
                        .overlay(Capsule().strokeBorder(AppTheme.border(scheme), lineWidth: 1))
                }

                Button {
                    Haptics.light()
                    appState.autoVerifySavedTickets()
                    appState.showToast("已按最新开奖与 2026 规则核对")
                } label: {
                    Text("验奖")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary(scheme))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(AppTheme.card(scheme)))
                        .overlay(Capsule().strokeBorder(AppTheme.border(scheme), lineWidth: 1))
                }

                Button {
                    Haptics.medium()
                    showAddPurchase = true
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "plus")
                            .font(.caption.weight(.bold))
                        Text("录单")
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(AppTheme.primaryCTAForeground(scheme))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(AppTheme.primaryCTA(scheme)))
                }
            }
        }
    }

    private var emptyCard: some View {
        VStack(spacing: 8) {
            Image(systemName: "ticket")
                .font(.largeTitle)
                .foregroundStyle(AppTheme.textSecondary(scheme))
            Text("选号本暂无记录")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary(scheme))
            Text("在「推荐」或「体检」页点击“入本”即可收藏号码，开奖后自动核对 2026 全部奖级（含福运奖）。")
                .font(.caption)
                .multilineTextAlignment(.center)
                .foregroundStyle(AppTheme.textSecondary(scheme))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
        .bentoCard()
    }

    private var ticketsSection: some View {
        let drawMap = Dictionary(uniqueKeysWithValues: appState.draws.map { ($0.issue, $0) })
        return VStack(spacing: 12) {
            ForEach(appState.visibleSavedTickets) { ticket in
                let matchedDraw = drawMap[ticket.targetIssue]
                let hitRedSet = Set(matchedDraw?.reds ?? [])
                let hitBlue = matchedDraw?.blue == ticket.blue

                PerforatedTicketContainer(notchYFraction: 0.56) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("第 \(ticket.targetIssue) 期 · \(ticket.style?.shortTitle ?? ticket.source.rawValue)")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(AppTheme.textPrimary(scheme))
                            if let tag = ticket.policyVersionTag {
                                Text(tag)
                                    .font(.system(size: 10, weight: .semibold))
                                    .monoNumeric()
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(AppTheme.cardElevated(scheme)))
                                    .foregroundStyle(AppTheme.textSecondary(scheme))
                            }
                            Spacer()
                            prizeBadge(for: ticket)
                        }

                        HStack(spacing: 6) {
                            ForEach(ticket.reds, id: \.self) { r in
                                LotteryBallView(
                                    number: r,
                                    kind: .red,
                                    size: .small,
                                    isSelected: true,
                                    isHighlightedHit: hitRedSet.contains(r)
                                )
                            }
                            Spacer(minLength: 2)
                            LotteryBallView(
                                number: ticket.blue,
                                kind: .blue,
                                size: .small,
                                isSelected: true,
                                isHighlightedHit: hitBlue
                            )
                        }

                        if !ticket.note.isEmpty || ticket.antiCrowdingScoreAtEntry != nil {
                            HStack(spacing: 8) {
                                if let ac = ticket.antiCrowdingScoreAtEntry {
                                    Text(String(format: "反拥挤 %.0f 分", ac))
                                        .font(.caption2)
                                        .monoNumeric()
                                        .foregroundStyle(AppTheme.textSecondary(scheme))
                                }
                                if !ticket.note.isEmpty {
                                    Text(ticket.note)
                                        .font(.caption2)
                                        .foregroundStyle(AppTheme.textSecondary(scheme))
                                        .lineLimit(1)
                                }
                            }
                        }
                    }
                } bottomContent: {
                    HStack(spacing: 8) {
                        Button {
                            appState.togglePurchased(ticketID: ticket.id)
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: ticket.isPurchased ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(ticket.isPurchased ? AppTheme.emerald : AppTheme.textSecondary(scheme))
                                Text(ticket.isPurchased ? "实买 ¥\(Int(ticket.betCost))" : "仅收藏")
                                    .font(.caption.weight(.semibold))
                                    .monoNumeric()
                                    .foregroundStyle(AppTheme.textPrimary(scheme))
                            }
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        HStack(spacing: 4) {
                            Button {
                                appState.updateTicketMultiplier(ticketID: ticket.id, multiplier: ticket.multiplier - 1)
                            } label: {
                                Image(systemName: "minus")
                                    .font(.system(size: 10, weight: .bold))
                                    .frame(width: 22, height: 22)
                                    .background(Circle().fill(AppTheme.cardElevated(scheme)))
                            }
                            .buttonStyle(.plain)
                            .disabled(ticket.multiplier <= 1)

                            Text("\(ticket.multiplier)倍")
                                .font(.caption2.weight(.bold))
                                .monoNumeric()
                                .foregroundStyle(ticket.multiplier >= 4 ? AppTheme.amber : AppTheme.textPrimary(scheme))
                                .frame(minWidth: 30)

                            Button {
                                appState.updateTicketMultiplier(ticketID: ticket.id, multiplier: ticket.multiplier + 1)
                            } label: {
                                Image(systemName: "plus")
                                    .font(.system(size: 10, weight: .bold))
                                    .frame(width: 22, height: 22)
                                    .background(Circle().fill(AppTheme.cardElevated(scheme)))
                            }
                            .buttonStyle(.plain)
                            .disabled(ticket.multiplier >= 99)
                        }

                        Button(role: .destructive) {
                            appState.deleteTicket(ticketID: ticket.id)
                        } label: {
                            Image(systemName: "trash")
                                .font(.caption2)
                                .foregroundStyle(AppTheme.textSecondary(scheme))
                                .padding(7)
                                .background(Circle().fill(AppTheme.cardElevated(scheme)))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func prizeBadge(for ticket: SavedTicket) -> some View {
        if let res = ticket.verifiedPrize {
            if res.tier == .none {
                Text("未中奖 (\(res.redHits)+\(res.blueHit ? 1 : 0))")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary(scheme))
            } else {
                Text("\(res.tier.rawValue) +¥\(Int(res.netTotal))")
                    .font(.caption2.weight(.bold))
                    .monoNumeric()
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(AppTheme.emeraldSoft))
                    .foregroundStyle(AppTheme.emerald)
            }
        } else {
            Text("待开奖")
                .font(.caption2.weight(.semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Capsule().fill(AppTheme.cardElevated(scheme)))
                .foregroundStyle(AppTheme.textSecondary(scheme))
        }
    }

    private var budgetSheet: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("¥\(Int(draftBudget))")
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .monoNumeric()
                TactileScrubberSlider(
                    title: "每月理性购彩预算上限",
                    valueLabel: "¥\(Int(draftBudget)) / 月",
                    value: $draftBudget,
                    range: 20...1000,
                    step: 20
                )
                Text("彩票属于公益娱乐消费，建议严格将月投入控制在可支配零花钱范围内。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Spacer()
            }
            .padding(24)
            .navigationTitle("调整月度预算")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        appState.config.budgetConfig.monthlyLimitYuan = draftBudget
                        appState.saveConfigChanges()
                        showBudgetEditor = false
                        Haptics.success()
                    }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { showBudgetEditor = false }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
