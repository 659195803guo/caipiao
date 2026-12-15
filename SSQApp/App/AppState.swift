import Foundation
import SwiftUI
import SSQCore
#if canImport(WidgetKit)
import WidgetKit
#endif

@MainActor
@Observable
public final class AppState {
    public var draws: [DrawRecord] = [] // 按期号降序
    public var auditReport: AuditReport?
    public var causalState: CausalRunningState = CausalRunningState()
    public var recommendations: [RecommendationStyle: [RecommendedTicket]] = [:]
    public var selectedStyle: RecommendationStyle = .compositeOptimal

    public var savedTickets: [SavedTicket] = []
    public var policies: [PolicyVersion] = [.initial]
    public var activePolicy: PolicyVersion = .initial
    public var backtestReport: WalkForwardReport?

    public var config: LocalStore.AppConfig = LocalStore.AppConfig()
    public var isSyncing: Bool = false
    public var isBacktesting: Bool = false
    public var toastMessage: String?

    private let store = LocalStore()
    private let fetcher = DirectFetcher()

    public init() {
        loadInitialData()
    }

    public var latestDraw: DrawRecord? { draws.first }

    public var nextExpectedIssue: String {
        guard let latest = latestDraw, let num = Int(latest.issue) else { return "下期" }
        return String(num + 1)
    }

    public var isSpecialProvisionActive: Bool {
        latestDraw?.isSpecialProvisionActive ?? false
    }

    public var ledgerSummary: LedgerSummary {
        PrizeEvaluator.computeLedger(tickets: savedTickets, budgetConfig: config.budgetConfig)
    }

    public func loadInitialData() {
        self.config = store.loadConfig()
        self.policies = store.loadPolicies()
        if let activeID = config.activePolicyID,
           let matched = policies.first(where: { $0.id == activeID }) {
            self.activePolicy = matched
        } else {
            self.activePolicy = policies.last ?? .initial
        }
        self.savedTickets = store.loadTickets()
        self.draws = store.loadDrawsWithSeedFallback()
        recomputeAllEngines()
    }

    public func recomputeAllEngines() {
        let currentDraws = draws
        let policy = activePolicy
        let special = isSpecialProvisionActive

        Task.detached(priority: .userInitiated) { [weak self] in
            let audit = RandomnessAudit.analyze(draws: currentDraws)
            let state = WalkForwardBacktest.buildLatestCausalState(from: currentDraws)
            let recs = TicketOptimizer.generateAllStyles(
                state: state,
                policy: policy,
                isSpecialProvisionActive: special,
                topK: 5
            )
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.auditReport = audit
                self.causalState = state
                self.recommendations = recs
                self.autoVerifySavedTickets()
                self.syncWidgetSnapshot()
            }
        }
    }

    public func regenerateStyle(_ style: RecommendationStyle) {
        let state = causalState
        let policy = activePolicy
        let special = isSpecialProvisionActive
        Task.detached(priority: .userInitiated) { [weak self] in
            let tickets = TicketOptimizer.generateTickets(
                state: state,
                policy: policy,
                style: style,
                isSpecialProvisionActive: special,
                topK: 5
            )
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.recommendations[style] = tickets
                self.syncWidgetSnapshot()
            }
        }
    }

    public func syncFromDomesticSources() async {
        guard !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }

        do {
            let result = try await fetcher.syncLatest(
                preferredSource: config.preferredSource,
                mirrorURLString: config.mirrorURL
            )
            let existingIssues = Set(draws.map(\.issue))
            var mergedMap: [String: DrawRecord] = [:]
            for d in draws { mergedMap[d.issue] = d }
            var added = 0
            for d in result.draws {
                if !existingIssues.contains(d.issue) { added += 1 }
                mergedMap[d.issue] = d
            }
            let updated = DrawRecord.applyHysteresisStates(to: Array(mergedMap.values), descending: true)
            self.draws = updated
            store.saveDraws(updated)
            recomputeAllEngines()
            Haptics.success()
            showToast("同步完成（\(result.sourceUsed.rawValue)）：共 \(updated.count) 期，新增 \(added) 期")
        } catch {
            showToast("同步失败：\(error.localizedDescription)")
        }
    }

    public func importRawText(_ text: String) {
        let parsed = HistoryParser.parseAny(text)
        guard !parsed.isEmpty else {
            showToast("未识别到有效开奖记录")
            return
        }
        let existingIssues = Set(draws.map(\.issue))
        var mergedMap: [String: DrawRecord] = [:]
        for d in draws { mergedMap[d.issue] = d }
        var added = 0
        for d in parsed {
            if !existingIssues.contains(d.issue) { added += 1 }
            mergedMap[d.issue] = d
        }
        let updated = DrawRecord.applyHysteresisStates(to: Array(mergedMap.values), descending: true)
        self.draws = updated
        store.saveDraws(updated)
        recomputeAllEngines()
        Haptics.success()
        showToast("已导入 \(parsed.count) 期（新增 \(added) 期）")
    }

    public func saveTicket(
        reds: [UInt8],
        blue: UInt8,
        style: RecommendationStyle?,
        isPurchased: Bool,
        multiplier: Int = 1,
        note: String = ""
    ) {
        let ticket = SavedTicket(
            targetIssue: nextExpectedIssue,
            reds: reds.sorted(),
            blue: blue,
            multiplier: multiplier,
            style: style,
            isPurchased: isPurchased,
            note: note
        )
        savedTickets.insert(ticket, at: 0)
        autoVerifySavedTickets()
        store.saveTickets(savedTickets)
        Haptics.success()
        showToast(isPurchased ? "已记入实买账本（第 \(ticket.targetIssue) 期）" : "已收藏到选号本")
    }

    public func togglePurchased(ticketID: UUID) {
        guard let idx = savedTickets.firstIndex(where: { $0.id == ticketID }) else { return }
        savedTickets[idx].isPurchased.toggle()
        store.saveTickets(savedTickets)
        Haptics.light()
    }

    public func deleteTicket(ticketID: UUID) {
        savedTickets.removeAll { $0.id == ticketID }
        store.saveTickets(savedTickets)
        Haptics.light()
    }

    public func autoVerifySavedTickets() {
        let drawMap = Dictionary(uniqueKeysWithValues: draws.map { ($0.issue, $0) })
        var changed = false
        for i in savedTickets.indices {
            if let draw = drawMap[savedTickets[i].targetIssue] {
                let evaluated = PrizeEvaluator.evaluate(
                    ticketReds: savedTickets[i].reds,
                    ticketBlue: savedTickets[i].blue,
                    multiplier: savedTickets[i].multiplier,
                    against: draw
                )
                if savedTickets[i].verifiedPrize != evaluated {
                    savedTickets[i].verifiedPrize = evaluated
                    changed = true
                }
            }
        }
        if changed {
            store.saveTickets(savedTickets)
        }
    }

    public func runWalkForwardEvolution(window: Int = 500) {
        guard !isBacktesting else { return }
        isBacktesting = true
        let currentDraws = draws
        let policy = activePolicy
        let algo = config.algorithm

        Task.detached(priority: .userInitiated) { [weak self] in
            let report = WalkForwardBacktest.run(
                history: currentDraws,
                currentPolicy: policy,
                evaluationWindow: window,
                algorithm: algo
            )
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.backtestReport = report
                self.isBacktesting = false
                Haptics.success()
            }
        }
    }

    public func applyCandidatePolicy(_ candidate: PolicyVersion) {
        policies.append(candidate)
        activePolicy = candidate
        config.activePolicyID = candidate.id
        store.savePolicies(policies)
        store.saveConfig(config)
        recomputeAllEngines()
        Haptics.success()
        showToast("已升级至策略 \(candidate.versionTag)")
    }

    public func rollbackPolicy(to policy: PolicyVersion) {
        activePolicy = policy
        config.activePolicyID = policy.id
        store.saveConfig(config)
        recomputeAllEngines()
        Haptics.medium()
        showToast("已安全回滚至策略 \(policy.versionTag)")
    }

    public func saveConfigChanges() {
        store.saveConfig(config)
    }

    public func exportDrawsJSON() -> String {
        let payload = SeedPayload(
            updatedAt: ISO8601DateFormatter().string(from: Date()),
            source: "SSQQuant-iOS",
            count: draws.count,
            data: draws
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(payload) else { return "[]" }
        return String(data: data, encoding: .utf8) ?? "[]"
    }

    public func showToast(_ msg: String) {
        toastMessage = msg
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(2.6))
            if self?.toastMessage == msg {
                self?.toastMessage = nil
            }
        }
    }

    private func syncWidgetSnapshot() {
        let top = recommendations[.compositeOptimal]?.first
        let snap = WidgetSharedSnapshot(
            updatedAt: Date(),
            latestDraw: latestDraw,
            nextIssue: nextExpectedIssue,
            topRecommended: top,
            totalDrawsCount: draws.count,
            activePolicyVersion: activePolicy.versionTag
        )
        store.writeWidgetSnapshot(snap)
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }
}
