import SwiftUI
import SSQCore

/// 选号本手动录单（6+1 单式、1~99 倍、快捷倍投胶囊、2026 个税悬崖预警、往期补录与来源标注）
public struct AddPurchaseSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    @State private var selectedReds: Set<UInt8> = []
    @State private var selectedBlue: UInt8 = 7
    @State private var targetIssue: String = ""
    @State private var multiplier: Int = 1
    @State private var source: TicketSource = .manual
    @State private var style: RecommendationStyle = .compositeOptimal
    @State private var isPurchased: Bool = true
    @State private var note: String = ""
    @State private var quickPasteText: String = ""

    private let quickMultipliers = [1, 2, 3, 5, 10]

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    quickPasteCard
                    ballPickerCard
                    issueAndMultiplierCard
                    sourceAndNoteCard
                    if let inspection = liveInspection {
                        previewScoreCard(inspection)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 30)
            }
            .background(AppTheme.canvas(scheme).ignoresSafeArea())
            .navigationTitle("录入购买 / 收藏")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { saveEntry() }
                        .fontWeight(.bold)
                        .disabled(selectedReds.count != 6)
                }
            }
            .onAppear {
                if targetIssue.isEmpty {
                    targetIssue = appState.nextExpectedIssue
                }
            }
        }
    }

    private var liveInspection: TicketInspectionReport? {
        guard selectedReds.count == 6 else { return nil }
        return MacroStructure.inspectTicket(
            redsOneBased: Array(selectedReds).sorted(),
            blueOneBased: selectedBlue,
            historyDescending: appState.draws
        )
    }

    private var quickPasteCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("快速粘贴（可选，如 04 11 16 24 29 33 + 07）")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.textSecondary(scheme))
            HStack(spacing: 8) {
                TextField("粘贴 7 个号码自动填球", text: $quickPasteText)
                    .textFieldStyle(.roundedBorder)
                    .font(.caption.monospaced())
                    .autocorrectionDisabled()
                Button("解析") {
                    parseQuickNumbers()
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.primaryCTAForeground(scheme))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Capsule().fill(AppTheme.primaryCTA(scheme)))
            }
        }
        .bentoCard(padding: 14)
    }

    private var ballPickerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("红球点选 (\(selectedReds.count)/6)")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
                Spacer()
                Button("随机补齐") {
                    Haptics.medium()
                    fillRandomRemaining()
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.emerald)

                Button("清空") {
                    Haptics.light()
                    selectedReds.removeAll()
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(AppTheme.textSecondary(scheme))
            }

            let redCols = Array(repeating: GridItem(.flexible(), spacing: 8), count: 7)
            LazyVGrid(columns: redCols, spacing: 8) {
                ForEach(UInt8(1)...UInt8(33), id: \.self) { num in
                    Button {
                        toggleRed(num)
                    } label: {
                        LotteryBallView(number: num, kind: .red, size: .small, isSelected: selectedReds.contains(num))
                    }
                    .buttonStyle(.plain)
                }
            }

            Divider()

            Text("蓝球点选 (\(String(format: "%02d", selectedBlue)))")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(AppTheme.textPrimary(scheme))

            let blueCols = Array(repeating: GridItem(.flexible(), spacing: 8), count: 8)
            LazyVGrid(columns: blueCols, spacing: 8) {
                ForEach(UInt8(1)...UInt8(16), id: \.self) { num in
                    Button {
                        Haptics.selection()
                        selectedBlue = num
                    } label: {
                        LotteryBallView(number: num, kind: .blue, size: .small, isSelected: selectedBlue == num)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .bentoCard(padding: 14)
    }

    private var issueAndMultiplierCard: some View {
        let taxAdvice = MultiplierTaxAdvisor.evaluate(multiplier: multiplier)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("期号与倍投")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
                Spacer()
                Text("投入 ¥\(Int(taxAdvice.betCost))")
                    .font(.subheadline.weight(.bold))
                    .monoNumeric()
                    .foregroundStyle(isPurchased ? AppTheme.emerald : AppTheme.textSecondary(scheme))
            }

            HStack {
                Text("目标期号")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary(scheme))
                TextField("如 \(appState.nextExpectedIssue)", text: $targetIssue)
                    .textFieldStyle(.roundedBorder)
                    .keyboardType(.numberPad)
                    .font(.caption.monospacedDigit())
                Button("下期") {
                    targetIssue = appState.nextExpectedIssue
                }
                .font(.caption2.weight(.semibold))
                .foregroundStyle(AppTheme.emerald)
            }

            HStack(spacing: 6) {
                ForEach(quickMultipliers, id: \.self) { m in
                    let active = multiplier == m
                    Button {
                        Haptics.selection()
                        multiplier = m
                    } label: {
                        Text("\(m)倍")
                            .font(.caption.weight(.bold))
                            .monoNumeric()
                            .foregroundStyle(active ? AppTheme.primaryCTAForeground(scheme) : AppTheme.textPrimary(scheme))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(active ? AppTheme.primaryCTA(scheme) : AppTheme.cardElevated(scheme)))
                    }
                    .buttonStyle(.plain)
                }
            }

            Stepper(value: $multiplier, in: 1...99) {
                Text("自定义倍数：\(multiplier) 倍（¥\(multiplier * 2)）")
                    .font(.caption.weight(.medium))
                    .monoNumeric()
                    .foregroundStyle(AppTheme.textPrimary(scheme))
            }

            if let warning = taxAdvice.warningMessage {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(AppTheme.amber)
                    Text(warning)
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textPrimary(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(AppTheme.amber.opacity(0.14)))
            }
        }
        .bentoCard(padding: 14)
    }

    private var sourceAndNoteCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle("记为已实际购买（计入本月预算与实盘概率归因）", isOn: $isPurchased)
                .font(.caption.weight(.semibold))

            Picker("选号来源", selection: $source) {
                ForEach(TicketSource.allCases) { src in
                    Text(src.rawValue).tag(src)
                }
            }
            .pickerStyle(.segmented)

            if source == .recommended {
                Picker("推荐流派", selection: $style) {
                    ForEach(RecommendationStyle.allCases) { st in
                        Text(st.shortTitle).tag(st)
                    }
                }
                .pickerStyle(.segmented)
            }

            TextField("备注（可选，例如：站点机选 / 守号）", text: $note)
                .textFieldStyle(.roundedBorder)
                .font(.caption)
        }
        .bentoCard(padding: 14)
    }

    private func previewScoreCard(_ report: TicketInspectionReport) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("录单即检 · 策略 \(appState.activePolicy.versionTag)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
                Text("AC \(report.macroMetrics.ac) · 和值 \(report.macroMetrics.sum) · 结构 \(String(format: "%.2f", report.structureScore))")
                    .font(.caption2)
                    .monoNumeric()
                    .foregroundStyle(AppTheme.textSecondary(scheme))
            }
            Spacer()
            Text(String(format: "反拥挤 %.0f 分", report.antiCrowdingScore))
                .font(.caption.weight(.bold))
                .monoNumeric()
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    Capsule().fill(
                        report.antiCrowdingScore >= 70
                            ? AppTheme.emeraldSoft
                            : AppTheme.amber.opacity(0.16)
                    )
                )
                .foregroundStyle(report.antiCrowdingScore >= 70 ? AppTheme.emerald : AppTheme.amber)
        }
        .bentoCard(padding: 14)
    }

    private func toggleRed(_ num: UInt8) {
        Haptics.selection()
        if selectedReds.contains(num) {
            selectedReds.remove(num)
        } else if selectedReds.count < 6 {
            selectedReds.insert(num)
        } else {
            appState.showToast("红球最多选 6 个")
        }
    }

    private func fillRandomRemaining() {
        var reds = selectedReds
        let remaining = Array(UInt8(1)...UInt8(33)).filter { !reds.contains($0) }.shuffled()
        for r in remaining where reds.count < 6 { reds.insert(r) }
        selectedReds = reds
        selectedBlue = UInt8.random(in: 1...16)
    }

    private func parseQuickNumbers() {
        let tokens = quickPasteText
            .components(separatedBy: CharacterSet.decimalDigits.inverted)
            .compactMap { UInt8($0) }
        guard tokens.count >= 7 else {
            appState.showToast("请粘贴 6 个红球 + 1 个蓝球（共 7 个数字）")
            return
        }
        let reds = Array(tokens.prefix(6))
        let blue = tokens[6]
        guard Set(reds).count == 6,
              reds.allSatisfy({ $0 >= 1 && $0 <= 33 }),
              (1...16).contains(blue) else {
            appState.showToast("号码范围需为红 01~33（不重复）、蓝 01~16")
            return
        }
        selectedReds = Set(reds)
        selectedBlue = blue
        Haptics.success()
    }

    private func saveEntry() {
        guard selectedReds.count == 6 else { return }
        let reds = Array(selectedReds).sorted()
        let report = liveInspection
        appState.saveTicket(
            reds: reds,
            blue: selectedBlue,
            style: source == .recommended ? style : nil,
            isPurchased: isPurchased,
            multiplier: multiplier,
            targetIssue: targetIssue,
            source: source,
            antiCrowdingScoreAtEntry: report?.antiCrowdingScore,
            structureScoreAtEntry: report?.structureScore,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        dismiss()
    }
}
