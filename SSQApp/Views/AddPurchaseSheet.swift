import SwiftUI
import PhotosUI
import SSQCore
#if canImport(UIKit)
import UIKit
#endif

/// 选号本手动 / OCR 拍票录单（6+1 单式、1~99 倍、快捷倍投胶囊、2026 个税悬崖预警、往期补录与来源标注）
public struct AddPurchaseSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    @State private var selectedReds: Set<UInt8> = []
    @State private var selectedBlue: UInt8 = 7
    @State private var targetIssue: String = ""
    @State private var multiplier: Int = 1
    @State private var source: TicketSource = .manual
    @State private var isPurchased: Bool = true
    @State private var note: String = ""
    @State private var quickPasteText: String = ""

    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var showCameraPicker: Bool = false
    @State private var isRunningOCR: Bool = false
    @State private var ocrCandidates: [OCRTicketCandidate] = []
    @State private var ocrStatusNote: String?

    private let quickMultipliers = [1, 2, 3, 5, 10]

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    ocrImportCard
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
            .onChange(of: selectedPhotoItem) { _, newItem in
                guard let newItem else { return }
                Task { await handlePickedPhoto(newItem) }
            }
            #if canImport(UIKit)
            .sheet(isPresented: $showCameraPicker) {
                CameraCaptureView { image in
                    Task { await handleCapturedImage(image) }
                }
            }
            #endif
        }
    }

    private var ocrImportCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("拍彩票 / 照片本地 OCR 识别", systemImage: "camera.viewfinder")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
                Spacer()
                if isRunningOCR {
                    ProgressView()
                        .scaleEffect(0.75)
                }
            }

            HStack(spacing: 8) {
                #if canImport(UIKit)
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button {
                        Haptics.light()
                        showCameraPicker = true
                    } label: {
                        Label("拍照识别", systemImage: "camera")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.primaryCTAForeground(scheme))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(Capsule().fill(AppTheme.primaryCTA(scheme)))
                    }
                    .buttonStyle(.plain)
                }
                #endif

                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Label("从相册识别", systemImage: "photo.on.rectangle")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary(scheme))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(AppTheme.cardElevated(scheme)))
                        .overlay(Capsule().strokeBorder(AppTheme.border(scheme), lineWidth: 1))
                }
            }

            if let ocrStatusNote {
                Text(ocrStatusNote)
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary(scheme))
            }

            if !ocrCandidates.isEmpty {
                Divider()
                Text("识别结果确认（点击填充或一键批量入账）：")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary(scheme))

                ForEach(ocrCandidates) { item in
                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.formattedString)
                                .font(.caption.weight(.bold))
                                .monoNumeric()
                                .foregroundStyle(AppTheme.textPrimary(scheme))
                            Text("\(item.multiplier)倍 · \(item.confidenceNote)")
                                .font(.system(size: 10))
                                .foregroundStyle(AppTheme.textSecondary(scheme))
                        }
                        Spacer()
                        Button("填球") {
                            selectedReds = Set(item.reds)
                            selectedBlue = item.blue
                            multiplier = item.multiplier
                            Haptics.selection()
                        }
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(AppTheme.cardElevated(scheme)))

                        Button {
                            ocrCandidates.removeAll { $0.id == item.id }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary(scheme))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(AppTheme.cardElevated(scheme)))
                }

                Button {
                    saveAllOCRCandidates()
                } label: {
                    Text("确认并将全部 \(ocrCandidates.count) 注记入账本")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(AppTheme.emerald))
                }
                .buttonStyle(.plain)
            }
        }
        .bentoCard(padding: 14)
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
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(AppTheme.emerald)
                    Text("自动归入 V2 全局最优解（\(appState.activePolicy.versionTag)）")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(AppTheme.emeraldSoft))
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
            style: source == .recommended ? .unifiedOptimal : nil,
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

    private func handlePickedPhoto(_ item: PhotosPickerItem) async {
        isRunningOCR = true
        defer { isRunningOCR = false }
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else {
                ocrStatusNote = "未能读取选中图片"
                return
            }
            let result = try await TicketOCRService.recognizeTicket(from: data)
            applyOCRResult(result)
        } catch {
            ocrStatusNote = "OCR 识别失败：\(error.localizedDescription)"
        }
    }

    #if canImport(UIKit)
    private func handleCapturedImage(_ image: UIImage) async {
        isRunningOCR = true
        defer { isRunningOCR = false }
        do {
            let result = try await TicketOCRService.recognizeTicket(from: image)
            applyOCRResult(result)
        } catch {
            ocrStatusNote = "OCR 识别失败：\(error.localizedDescription)"
        }
    }
    #endif

    private func applyOCRResult(_ result: OCRParseResult) {
        if let issue = result.targetIssue, !issue.isEmpty {
            targetIssue = issue
        }
        if let mult = result.multiplier {
            multiplier = mult
        }
        ocrCandidates = result.entries
        if let first = result.entries.first {
            selectedReds = Set(first.reds)
            selectedBlue = first.blue
            ocrStatusNote = "识别出 \(result.entries.count) 注号码（请核对后入账）"
            Haptics.success()
        } else {
            ocrStatusNote = "未识别到完整 6+1 号码，请保持号码区域清晰或手动填球"
        }
    }

    private func saveAllOCRCandidates() {
        for item in ocrCandidates {
            let inspection = MacroStructure.inspectTicket(
                redsOneBased: item.reds,
                blueOneBased: item.blue,
                historyDescending: appState.draws
            )
            appState.saveTicket(
                reds: item.reds,
                blue: item.blue,
                style: source == .recommended ? .unifiedOptimal : nil,
                isPurchased: isPurchased,
                multiplier: item.multiplier,
                targetIssue: targetIssue,
                source: source,
                antiCrowdingScoreAtEntry: inspection.antiCrowdingScore,
                structureScoreAtEntry: inspection.structureScore,
                note: note.isEmpty ? "OCR 识票入账" : note
            )
        }
        dismiss()
    }
}

#if canImport(UIKit)
private struct CameraCaptureView: UIViewControllerRepresentable {
    var onImage: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: CameraCaptureView
        init(_ parent: CameraCaptureView) { self.parent = parent }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let img = info[.originalImage] as? UIImage {
                parent.onImage(img)
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
#endif
