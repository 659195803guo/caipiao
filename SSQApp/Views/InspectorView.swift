import SwiftUI
import SSQCore

/// Tab 3：自选号码数学体检器（半圆弧形反拥挤仪表盘 + 33红/16蓝触感点选 + 10项形态诊断）
public struct InspectorView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.colorScheme) private var scheme

    @State private var selectedReds: Set<UInt8> = [4, 14, 20, 25, 32, 33]
    @State private var selectedBlue: UInt8 = 14

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                headerRow
                gaugeAndCollisionCard
                ballPickerSection
                if let report {
                    diagnosticsGrid(report)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 100)
        }
        .scrollIndicators(.hidden)
    }

    private var report: TicketInspectionReport? {
        guard selectedReds.count == 6 else { return nil }
        return MacroStructure.inspectTicket(
            redsOneBased: Array(selectedReds).sorted(),
            blueOneBased: selectedBlue,
            historyDescending: appState.draws
        )
    }

    private var headerRow: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("TICKET INSPECTOR")
                    .font(.caption.weight(.bold))
                    .tracking(1.4)
                    .foregroundStyle(AppTheme.textSecondary(scheme))
                Text("自选号码数学体检")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
            }
            Spacer()
            Button {
                Haptics.medium()
                fillRandomRemaining()
            } label: {
                Text("随机补齐")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.primaryCTAForeground(scheme))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(AppTheme.primaryCTA(scheme)))
            }
        }
    }

    private var gaugeAndCollisionCard: some View {
        VStack(spacing: 8) {
            if let report {
                SemiCircularGauge(
                    value: report.antiCrowdingScore,
                    title: "反大众拥挤分",
                    subtitle: report.antiCrowdingScore >= 70 ? "低撞号高 EV 区间" : (report.antiCrowdingScore >= 40 ? "常规随机区间" : "⚠️ 大众扎堆高拥挤"),
                    accentColor: report.antiCrowdingScore >= 70 ? AppTheme.emerald : (report.antiCrowdingScore >= 40 ? AppTheme.amber : AppTheme.redBallMid)
                )

                HStack(spacing: 8) {
                    if report.isHistoricalExactMatch {
                        Label("历史曾完整开出（第 \(report.matchedIssues.joined(separator: ",")) 期）", systemImage: "exclamationmark.triangle.fill")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(AppTheme.redBallMid)
                    } else {
                        Label("3,500+ 期历史无全同撞号 · 结构分 \(String(format: "%.2f", report.structureScore))", systemImage: "checkmark.seal.fill")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(AppTheme.emerald)
                    }
                }

                HStack(spacing: 10) {
                    Button {
                        appState.saveTicket(
                            reds: Array(selectedReds).sorted(),
                            blue: selectedBlue,
                            style: nil,
                            isPurchased: false,
                            source: .manual,
                            antiCrowdingScoreAtEntry: report.antiCrowdingScore,
                            structureScoreAtEntry: report.structureScore,
                            note: "体检收藏"
                        )
                    } label: {
                        Text("收藏到选号本")
                            .font(.caption.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Capsule().fill(AppTheme.cardElevated(scheme)))
                            .foregroundStyle(AppTheme.textPrimary(scheme))
                    }

                    Button {
                        appState.saveTicket(
                            reds: Array(selectedReds).sorted(),
                            blue: selectedBlue,
                            style: nil,
                            isPurchased: true,
                            source: .manual,
                            antiCrowdingScoreAtEntry: report.antiCrowdingScore,
                            structureScoreAtEntry: report.structureScore,
                            note: "体检记账"
                        )
                    } label: {
                        Text("记为已购买 (¥2)")
                            .font(.caption.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Capsule().fill(AppTheme.primaryCTA(scheme)))
                            .foregroundStyle(AppTheme.primaryCTAForeground(scheme))
                    }
                }
                .padding(.top, 4)
            } else {
                VStack(spacing: 8) {
                    Text("已选 \(selectedReds.count) / 6 个红球 + 1 个蓝球")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary(scheme))
                    Text("请从下方点选满 6 个红球，立即生成 10 项形态体检与反拥挤评分")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                }
                .padding(.vertical, 24)
            }
        }
        .bentoCard()
    }

    private var ballPickerSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("红球点选 (\(selectedReds.count)/6)")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
                Spacer()
                Button("清空") {
                    Haptics.light()
                    selectedReds.removeAll()
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(AppTheme.textSecondary(scheme))
            }

            let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 7)
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(UInt8(1)...UInt8(33), id: \.self) { num in
                    let active = selectedReds.contains(num)
                    Button {
                        toggleRed(num)
                    } label: {
                        LotteryBallView(number: num, kind: .red, size: .small, isSelected: active)
                    }
                    .buttonStyle(.plain)
                }
            }

            Divider()

            Text("蓝球点选 (\(String(format: "%02d", selectedBlue)))")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(AppTheme.textPrimary(scheme))

            let blueColumns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 8)
            LazyVGrid(columns: blueColumns, spacing: 8) {
                ForEach(UInt8(1)...UInt8(16), id: \.self) { num in
                    let active = selectedBlue == num
                    Button {
                        Haptics.selection()
                        selectedBlue = num
                    } label: {
                        LotteryBallView(number: num, kind: .blue, size: .small, isSelected: active)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .bentoCard()
    }

    private func diagnosticsGrid(_ report: TicketInspectionReport) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("诊断建议与 10 项形态指标")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(AppTheme.textPrimary(scheme))

            ForEach(report.adviceList, id: \.self) { tip in
                Text("• \(tip)")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary(scheme))
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(report.diagnosticItems) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(item.name)
                                .font(.caption2)
                                .foregroundStyle(AppTheme.textSecondary(scheme))
                            Spacer()
                            Circle()
                                .fill(item.isInCoreZone ? AppTheme.emerald : AppTheme.amber)
                                .frame(width: 7, height: 7)
                        }
                        Text(item.valueDisplay)
                            .font(.subheadline.weight(.bold))
                            .monoNumeric()
                            .foregroundStyle(AppTheme.textPrimary(scheme))
                        Text("全空间占比 \(String(format: "%.1f%%", item.exactProbabilityPct))")
                            .font(.caption2)
                            .monoNumeric()
                            .foregroundStyle(AppTheme.textSecondary(scheme))
                    }
                    .padding(11)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AppTheme.cardElevated(scheme)))
                }
            }
        }
        .bentoCard()
    }

    private func toggleRed(_ num: UInt8) {
        Haptics.selection()
        if selectedReds.contains(num) {
            selectedReds.remove(num)
        } else if selectedReds.count < 6 {
            selectedReds.insert(num)
        } else {
            appState.showToast("红球最多选 6 个，请先取消 1 个")
        }
    }

    private func fillRandomRemaining() {
        var reds = selectedReds
        let remaining = Array(UInt8(1)...UInt8(33)).filter { !reds.contains($0) }.shuffled()
        for r in remaining where reds.count < 6 {
            reds.insert(r)
        }
        if reds.count > 6 {
            reds = Set(reds.prefix(6))
        }
        selectedReds = reds
        selectedBlue = UInt8.random(in: 1...16)
    }
}
