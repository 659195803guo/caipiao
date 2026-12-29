import Foundation
import SwiftUI
import SSQCore
#if canImport(WidgetKit)
import WidgetKit
#endif
#if canImport(UIKit)
import UIKit
#endif

@MainActor
@Observable
public final class AppState {
    public var draws: [DrawRecord] = [] // 按期号降序
    public var auditReport: AuditReport?
    public var causalState: CausalRunningState = CausalRunningState()
    public var optimalResult: GlobalOptimalResult?
    public var shadowPicks: [ShadowArmID: RecommendedTicket] = [:]

    public var savedTickets: [SavedTicket] = []
    public var policies: [PolicyVersion] = [.initial]
    public var activePolicy: PolicyVersion = .initial
    public var journal: [EvolutionJournalEntry] = []
    public var snapshots: [RecommendationSnapshot] = []
    public var tunerState: AutoTunerState = .initial
    public var shadowArena: ShadowArenaState = .initial
    public var isRunningShadowArena: Bool = false
    public var shadowArenaProgress: Double = 0.0
    public var isRunningMonteCarlo: Bool = false
    public var deviationReport: DeviationReport?
    public var topPickTicket: RecommendedTicket?
    public var backtestReport: WalkForwardReport?

    public var config: LocalStore.AppConfig = LocalStore.AppConfig()
    public var isSyncing: Bool = false
    public var isBacktesting: Bool = false
    public var isCloudSyncing: Bool = false
    public var lastCloudSyncAt: Date?
    public var availableUpdate: AppUpdateInfo?
    public var isCheckingUpdate: Bool = false
    public var updateBannerDismissed: Bool = false
    public var toastMessage: String?

    private let store = LocalStore()
    private let fetcher = DirectFetcher()
    private let cloudService = CloudVaultService()
    private let updateService = AppUpdateService()

    public init() {
        loadInitialData()
        Task { [weak self] in
            await self?.checkForAppUpdate(silent: true)
        }
    }

    public var latestDraw: DrawRecord? { draws.first }

    public var nextExpectedIssue: String {
        guard let latest = latestDraw, let num = Int(latest.issue) else { return "下期" }
        return String(num + 1)
    }

    public var isSpecialProvisionActive: Bool {
        latestDraw?.isSpecialProvisionActive ?? false
    }

    public var visibleSavedTickets: [SavedTicket] {
        savedTickets.filter { !$0.isDeleted }
    }

    public var ledgerSummary: LedgerSummary {
        PrizeEvaluator.computeLedger(tickets: savedTickets, budgetConfig: config.budgetConfig)
    }

    public var purchaseAnalytics: PurchaseAnalyticsReport {
        PurchaseAnalytics.analyze(tickets: savedTickets, draws: draws)
    }

    public var currentDeviceName: String {
        #if canImport(UIKit)
        return UIDevice.current.name
        #else
        return "iPhone"
        #endif
    }

    public var hasCloudTokenConfigured: Bool {
        !(KeychainHelper.load() ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !config.cloudRepoOwner.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !config.cloudRepoName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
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
        self.journal = store.loadJournal()
        self.snapshots = store.loadSnapshots()
        self.tunerState = store.loadTunerState()
        self.shadowArena = store.loadShadowArena()
        self.draws = store.loadDrawsWithSeedFallback()
        recomputeDeviationReport()
        recomputeAllEngines()
        // 若尚未完成全量历史因果预热（或有新历史待补跑），低优先级无感后台启动
        if !shadowArena.isWarmStartCompleted || shadowArena.warmStartDrawCount < draws.count - 5 {
            runDeepShadowSimulation(silent: true)
        }
    }

    public func recomputeAllEngines() {
        let currentDraws = draws
        let policy = activePolicy
        let special = isSpecialProvisionActive
        let tempScale = max(policy.temperatureScale, tunerState.temperatureScale)
        let poolYuan = latestDraw?.poolAmount ?? 1_200_000_000.0

        Task.detached(priority: .userInitiated) { [weak self] in
            let audit = RandomnessAudit.analyze(draws: currentDraws)
            let state = WalkForwardBacktest.buildLatestCausalState(from: currentDraws)
            let redDist = FactorEngine.computeRedDistribution(
                state: state,
                weights: policy.redWeights,
                temperatureScale: tempScale
            )
            let blueDist = FactorEngine.computeBlueDistribution(
                state: state,
                weights: policy.blueWeights,
                temperatureScale: tempScale
            )
            let optimal = GlobalOptimalSolver.solveExact(
                state: state,
                policy: policy,
                poolYuan: poolYuan,
                isSpecialProvisionActive: special,
                temperatureScale: tempScale * policy.activeShadowArm.temperatureMultiplier
            )
            let shadows = GlobalOptimalSolver.solveAllShadowArms(
                state: state,
                policy: policy,
                poolYuan: poolYuan,
                isSpecialProvisionActive: special
            )
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.auditReport = audit
                self.causalState = state
                self.optimalResult = optimal
                self.shadowPicks = shadows
                self.topPickTicket = optimal.ticket
                self.autoVerifySavedTickets()
                self.upsertCurrentSnapshot(
                    targetIssue: self.nextExpectedIssue,
                    optimal: optimal,
                    shadows: shadows,
                    redProbs: redDist.probs,
                    blueProbs: blueDist.probs
                )
                self.settleSnapshotsAndRunAutoTuner()
                self.recomputeDeviationReport()
                self.syncWidgetSnapshot()
            }
        }
    }

    /// 后台三层模拟实验室：全量 3,541 期严格因果回放 + 近 300 期 8 路影子赛马竞技
    public func runDeepShadowSimulation(silent: Bool = false) {
        guard !isRunningShadowArena else { return }
        let currentDraws = draws
        let currentPolicy = activePolicy
        guard currentDraws.count >= 80 else { return }

        isRunningShadowArena = true
        shadowArenaProgress = 0.0

        let onProgress: @Sendable (Double) -> Void = { [weak self] progress in
            Task { @MainActor in
                self?.shadowArenaProgress = progress
            }
        }

        Task.detached(priority: .utility) { [weak self] in
            let (newArena, evolvedPolicy) = ShadowSimulationArena.runHistoricalWarmStart(
                draws: currentDraws,
                initialPolicy: currentPolicy,
                shadowReplayWindow: 300,
                progressHandler: onProgress
            )
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.shadowArena = newArena
                self.store.saveShadowArena(newArena)
                self.isRunningShadowArena = false
                self.shadowArenaProgress = 1.0

                // 若当前仍是初始 v1.0，则平滑启用全量历史因果预热后的 V2 权重
                let shouldPromoteWarmStart = self.activePolicy.versionTag == "v1.0" || !silent
                if shouldPromoteWarmStart {
                    let prevTag = self.activePolicy.versionTag
                    let entry = EvolutionJournalEntry(
                        action: .selfCritique,
                        fromVersion: prevTag,
                        toVersion: evolvedPolicy.versionTag,
                        summary: "全量 \(newArena.warmStartDrawCount) 期因果回放 + \(newArena.shadowReplayDraws) 期 8 路影子演练完成",
                        livePurchasedBets: self.purchaseAnalytics.totalPurchasedBets,
                        deviceName: self.currentDeviceName
                    )
                    self.journal.insert(entry, at: 0)
                    self.policies.append(evolvedPolicy)
                    self.activePolicy = evolvedPolicy
                    self.config.activePolicyID = evolvedPolicy.id
                    self.store.saveJournal(self.journal)
                    self.store.savePolicies(self.policies)
                    self.store.saveConfig(self.config)
                    self.recomputeAllEngines()
                }
                if !silent {
                    Haptics.success()
                    self.showToast("已完成全量 \(newArena.warmStartDrawCount) 期因果模拟演练")
                }
            }
        }
    }

    /// 蒙特卡洛零假设与漂移压测校准（严格隔离：绝不污染真实选球偏好）
    public func runMonteCarloCalibration() {
        guard !isRunningMonteCarlo else { return }
        isRunningMonteCarlo = true

        Task.detached(priority: .utility) { [weak self] in
            let res = ShadowSimulationArena.runMonteCarloCalibration(trajectories: 200, drawsPerTrajectory: 120)
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.shadowArena.monteCarloCalibration = res
                self.store.saveShadowArena(self.shadowArena)
                self.isRunningMonteCarlo = false
                Haptics.success()
                self.showToast(res.summary)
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
        targetIssue: String? = nil,
        source: TicketSource? = nil,
        antiCrowdingScoreAtEntry: Double? = nil,
        structureScoreAtEntry: Double? = nil,
        note: String = "",
        snapshotTicketID: UUID? = nil
    ) {
        let resolvedIssue = (targetIssue?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 } ?? nextExpectedIssue
        let sortedReds = reds.sorted()
        let now = Date()

        // 自动匹配当期快照中的推荐注码并关联 snapshotTicketID
        var matchedSnapshotTicketID = snapshotTicketID
        if isPurchased, let sIdx = snapshots.firstIndex(where: { $0.targetIssue == resolvedIssue }) {
            if matchedSnapshotTicketID == nil,
               let match = snapshots[sIdx].styleTickets.first(where: { $0.reds == sortedReds && $0.blue == blue }) {
                matchedSnapshotTicketID = match.id
            }
            if let mid = matchedSnapshotTicketID {
                if !snapshots[sIdx].purchasedTicketIDs.contains(mid) {
                    snapshots[sIdx].purchasedTicketIDs.append(mid)
                }
                snapshots[sIdx].freeze(at: now)
                store.saveSnapshots(snapshots)
            }
        }

        let ticket = SavedTicket(
            createdAt: now,
            updatedAt: now,
            targetIssue: resolvedIssue,
            reds: sortedReds,
            blue: blue,
            multiplier: multiplier,
            style: style,
            source: source ?? (style != nil ? .recommended : .manual),
            policyVersionTag: activePolicy.versionTag,
            antiCrowdingScoreAtEntry: antiCrowdingScoreAtEntry,
            structureScoreAtEntry: structureScoreAtEntry,
            isPurchased: isPurchased,
            isDeleted: false,
            note: note,
            snapshotTicketID: matchedSnapshotTicketID
        )
        savedTickets.insert(ticket, at: 0)
        autoVerifySavedTickets()
        store.saveTickets(savedTickets)
        recomputeDeviationReport()
        Haptics.success()
        showToast(isPurchased ? "已记入实买账本（第 \(ticket.targetIssue) 期 · \(ticket.multiplier)倍）" : "已收藏到选号本")
        triggerAutoCloudSyncIfEnabled()
    }

    /// 推荐页一键「我买了这注」（含月度预算上限、个税悬崖与连亏追损检验，并在命中快照后立刻冻结防篡改）
    public func evaluatePurchaseGuard(multiplier: Int) -> (allowed: Bool, warnings: [String]) {
        let cost = Double(max(1, min(99, multiplier))) * 2.0
        let ledger = ledgerSummary
        var warnings: [String] = []
        if ledger.currentMonthCost + cost > ledger.monthlyLimit {
            warnings.append("本月累计投入将达到 ¥\(Int(ledger.currentMonthCost + cost))，已超出月度预算上限 ¥\(Int(ledger.monthlyLimit))。")
            return (false, warnings)
        }
        if let taxWarn = MultiplierTaxAdvisor.evaluate(multiplier: multiplier).warningMessage {
            warnings.append(taxWarn)
        }
        if let econ = deviationReport?.economics, econ.consecutiveLossStreak >= 5 && multiplier > 1 {
            warnings.append("连续 \(econ.consecutiveLossStreak) 期未中，加倍投注不改变负期望，建议回归平注 1 倍。")
        }
        return (true, warnings)
    }

    public func isRecommendedTicketPurchased(_ ticket: RecommendedTicket, issue: String? = nil) -> Bool {
        let target = issue ?? nextExpectedIssue
        let sortedReds = ticket.reds.sorted()
        return savedTickets.contains {
            !$0.isDeleted && $0.isPurchased && $0.targetIssue == target && $0.reds == sortedReds && $0.blue == ticket.blue
        }
    }

    @discardableResult
    public func markRecommendedTicketPurchased(_ ticket: RecommendedTicket, multiplier: Int = 1) -> (allowed: Bool, warning: String?) {
        let guardResult = evaluatePurchaseGuard(multiplier: multiplier)
        guard guardResult.allowed else {
            let msg = guardResult.warnings.first ?? "超出月度预算上限"
            showToast(msg)
            return (false, msg)
        }

        let issue = nextExpectedIssue
        let sortedReds = ticket.reds.sorted()
        var matchedID: UUID?
        if let sIdx = snapshots.firstIndex(where: { $0.targetIssue == issue }),
           let snapTicket = snapshots[sIdx].styleTickets.first(where: { $0.reds == sortedReds && $0.blue == ticket.blue }) {
            matchedID = snapTicket.id
        }

        saveTicket(
            reds: sortedReds,
            blue: ticket.blue,
            style: ticket.style,
            isPurchased: true,
            multiplier: multiplier,
            targetIssue: issue,
            source: .recommended,
            antiCrowdingScoreAtEntry: ticket.antiCrowdingScore,
            structureScoreAtEntry: ticket.structureScore,
            note: "推荐页一键标记",
            snapshotTicketID: matchedID
        )
        return (true, guardResult.warnings.first)
    }

    public func updateTicketMultiplier(ticketID: UUID, multiplier: Int) {
        guard let idx = savedTickets.firstIndex(where: { $0.id == ticketID }) else { return }
        let clamped = max(1, min(99, multiplier))
        guard savedTickets[idx].multiplier != clamped else { return }
        savedTickets[idx].multiplier = clamped
        savedTickets[idx].updatedAt = Date()
        savedTickets[idx].verifiedPrize = nil
        autoVerifySavedTickets()
        store.saveTickets(savedTickets)
        Haptics.selection()
        triggerAutoCloudSyncIfEnabled()
    }

    public func togglePurchased(ticketID: UUID) {
        guard let idx = savedTickets.firstIndex(where: { $0.id == ticketID }) else { return }
        savedTickets[idx].isPurchased.toggle()
        savedTickets[idx].updatedAt = Date()
        store.saveTickets(savedTickets)
        Haptics.light()
        triggerAutoCloudSyncIfEnabled()
    }

    public func deleteTicket(ticketID: UUID) {
        guard let idx = savedTickets.firstIndex(where: { $0.id == ticketID }) else { return }
        savedTickets[idx].isDeleted = true
        savedTickets[idx].updatedAt = Date()
        store.saveTickets(savedTickets)
        Haptics.light()
        triggerAutoCloudSyncIfEnabled()
    }

    public func autoVerifySavedTickets() {
        let drawMap = Dictionary(uniqueKeysWithValues: draws.map { ($0.issue, $0) })
        var changed = false
        for i in savedTickets.indices where !savedTickets[i].isDeleted {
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
        let prevTag = activePolicy.versionTag
        let analytics = purchaseAnalytics
        let entry = EvolutionJournalEntry(
            action: .upgrade,
            fromVersion: prevTag,
            toVersion: candidate.versionTag,
            summary: candidate.note,
            livePurchasedBets: analytics.totalPurchasedBets,
            avgAntiCrowdingScore: analytics.totalPurchasedTickets > 0 ? analytics.avgAntiCrowdingScore : nil,
            deviceName: currentDeviceName
        )
        journal.insert(entry, at: 0)
        policies.append(candidate)
        activePolicy = candidate
        config.activePolicyID = candidate.id
        store.saveJournal(journal)
        store.savePolicies(policies)
        store.saveConfig(config)
        recomputeAllEngines()
        Haptics.success()
        showToast("已升级至策略 \(candidate.versionTag)")
        triggerAutoCloudSyncIfEnabled()
    }

    public func rollbackPolicy(to policy: PolicyVersion) {
        let prevTag = activePolicy.versionTag
        let analytics = purchaseAnalytics
        let entry = EvolutionJournalEntry(
            action: .rollback,
            fromVersion: prevTag,
            toVersion: policy.versionTag,
            summary: "手动回滚策略版本",
            livePurchasedBets: analytics.totalPurchasedBets,
            avgAntiCrowdingScore: analytics.totalPurchasedTickets > 0 ? analytics.avgAntiCrowdingScore : nil,
            deviceName: currentDeviceName
        )
        journal.insert(entry, at: 0)
        activePolicy = policy
        config.activePolicyID = policy.id
        store.saveJournal(journal)
        store.saveConfig(config)
        recomputeAllEngines()
        Haptics.medium()
        showToast("已安全回滚至策略 \(policy.versionTag)")
        triggerAutoCloudSyncIfEnabled()
    }

    public func saveConfigChanges() {
        store.saveConfig(config)
    }

    // MARK: - 期前快照、全自动闭环调权与偏差报告

    public func recomputeDeviationReport() {
        self.deviationReport = DeviationEngine.analyze(
            snapshots: snapshots,
            tickets: savedTickets,
            draws: draws,
            tunerState: tunerState,
            budgetConfig: config.budgetConfig
        )
    }

    private func upsertCurrentSnapshot(
        targetIssue: String,
        optimal: GlobalOptimalResult,
        shadows: [ShadowArmID: RecommendedTicket],
        redProbs: [Double],
        blueProbs: [Double]
    ) {
        guard targetIssue != "下期" else { return }

        // 自动冻结已开奖期号或过往未冻结快照，杜绝事后改写
        let drawIssueSet = Set(draws.map(\.issue))
        var frozeAny = false
        for i in snapshots.indices where !snapshots[i].isFrozen {
            if drawIssueSet.contains(snapshots[i].targetIssue) || snapshots[i].targetIssue < targetIssue {
                snapshots[i].freeze()
                frozeAny = true
            }
        }

        // 若当期快照已经冻结（已标记实买或已停售），绝对不允许覆盖
        if let existing = snapshots.first(where: { $0.targetIssue == targetIssue }), existing.isFrozen {
            if frozeAny { store.saveSnapshots(snapshots) }
            return
        }

        let poolYuan = latestDraw?.poolAmount ?? 1_200_000_000.0
        let special = isSpecialProvisionActive

        var snapshotTickets: [SnapshotTicket] = []
        // 1. 唯一正式全局最优解
        snapshotTickets.append(SnapshotTicket(
            group: .optimal,
            style: .unifiedOptimal,
            shadowArm: optimal.activeArm,
            rank: 1,
            reds: optimal.ticket.reds,
            blue: optimal.ticket.blue,
            antiCrowdingScore: optimal.ticket.antiCrowdingScore,
            structureScore: optimal.ticket.structureScore,
            modeledPostTaxEV: optimal.afterTaxEV
        ))
        // 2. 8 路影子挑战者
        for (idx, arm) in ShadowArmID.allCases.enumerated() {
            guard let t = shadows[arm] else { continue }
            let ev = AntiCrowdingEV.simulateAfterTaxEV(
                antiCrowdingScore: t.antiCrowdingScore,
                poolAmountYuan: poolYuan,
                isSpecialProvisionActive: special
            ).totalAfterTaxEV
            snapshotTickets.append(SnapshotTicket(
                group: .shadowChallenger,
                style: .unifiedOptimal,
                shadowArm: arm,
                rank: idx + 1,
                reds: t.reds,
                blue: t.blue,
                antiCrowdingScore: t.antiCrowdingScore,
                structureScore: t.structureScore,
                modeledPostTaxEV: ev
            ))
        }

        // 3. 32 注确定性配对随机对照
        let seed = RecommendationSnapshot.makeSeed(forIssue: targetIssue)
        let ctrlTickets = RecommendationSnapshot.generateControlTickets(
            seed: seed,
            count: ShadowSimulationArena.defaultControlCount,
            prevMask: causalState.prevRedMask,
            histExactSet: causalState.histExactSet,
            poolYuan: poolYuan,
            isSpecialProvisionActive: special
        )
        snapshotTickets.append(contentsOf: ctrlTickets)

        let snap = RecommendationSnapshot(
            targetIssue: targetIssue,
            capturedAt: Date(),
            policyVersionTag: activePolicy.versionTag,
            tunerVersionTag: tunerState.versionTag,
            isSpecialProvisionActive: special,
            poolAmountAtCapture: latestDraw?.poolAmount,
            promoRuleID: nil,
            redProbs: redProbs,
            blueProbs: blueProbs,
            styleWeightsAtCapture: tunerState.styleWeights,
            tickets: snapshotTickets,
            purchasedTicketIDs: [],
            isFrozen: false,
            frozenAt: nil,
            randomSeed: seed
        )

        if let idx = snapshots.firstIndex(where: { $0.targetIssue == targetIssue }) {
            snapshots[idx] = snap
        } else {
            snapshots.insert(snap, at: 0)
            snapshots.sort { $0.targetIssue > $1.targetIssue }
        }
        store.saveSnapshots(snapshots)
    }

    private func settleSnapshotsAndRunAutoTuner() {
        let drawMap = Dictionary(uniqueKeysWithValues: draws.filter(\.isValid).map { ($0.issue, $0) })
        var snapChanged = false
        for i in snapshots.indices where drawMap[snapshots[i].targetIssue] != nil && !snapshots[i].isFrozen {
            snapshots[i].freeze()
            snapChanged = true
        }
        if snapChanged {
            store.saveSnapshots(snapshots)
        }

        // 1. V2 实盘逐期 6 维自我剖析 + 影子赛马 + 在线微调（按期号严格幂等）
        let processedLive = Set(shadowArena.processedLiveIssues)
        let pendingLiveSnaps = snapshots
            .filter { drawMap[$0.targetIssue] != nil && $0.optimalTicket != nil && !processedLive.contains($0.targetIssue) }
            .sorted { $0.targetIssue < $1.targetIssue }

        if !pendingLiveSnaps.isEmpty {
            var arenaUpdated = shadowArena
            var policyUpdated = activePolicy
            var liveActions: [AutoTunerAction] = []
            let ascDraws = draws.filter(\.isValid).sorted { $0.issue < $1.issue }

            for snap in pendingLiveSnaps {
                guard let draw = drawMap[snap.targetIssue] else { continue }
                let priorDraws = ascDraws.filter { $0.issue < draw.issue }
                guard !priorDraws.isEmpty else { continue }
                let stateBefore = WalkForwardBacktest.buildLatestCausalState(from: priorDraws)
                let step = ShadowSimulationArena.stepLiveDraw(
                    arena: arenaUpdated,
                    policy: policyUpdated,
                    snapshot: snap,
                    draw: draw,
                    causalStateBeforeDraw: stateBefore
                )
                arenaUpdated = step.newArena
                policyUpdated = step.newPolicy
                liveActions.append(contentsOf: step.actions)
            }

            if arenaUpdated != shadowArena || policyUpdated != activePolicy {
                self.shadowArena = arenaUpdated
                self.store.saveShadowArena(arenaUpdated)
                if policyUpdated.redWeights != activePolicy.redWeights
                    || policyUpdated.blueWeights != activePolicy.blueWeights
                    || policyUpdated.activeShadowArm != activePolicy.activeShadowArm
                    || policyUpdated.temperatureScale != activePolicy.temperatureScale {
                    self.activePolicy = policyUpdated
                    if !self.policies.contains(where: { $0.id == policyUpdated.id }) {
                        self.policies.append(policyUpdated)
                    }
                    self.config.activePolicyID = policyUpdated.id
                    self.store.savePolicies(self.policies)
                    self.store.saveConfig(self.config)
                }
                for act in liveActions {
                    let entry = EvolutionJournalEntry(
                        action: act.kind,
                        fromVersion: act.fromVersion,
                        toVersion: act.toVersion,
                        summary: "第 \(act.issue) 期：" + act.summary,
                        livePurchasedBets: purchaseAnalytics.totalPurchasedBets,
                        deviceName: currentDeviceName
                    )
                    journal.insert(entry, at: 0)
                    showToast(act.summary)
                }
                if !liveActions.isEmpty {
                    store.saveJournal(journal)
                    triggerAutoCloudSyncIfEnabled()
                }
            }
        }

        // 2. 兼容旧版 4 流派历史快照结算
        let (nextTuner, actions) = AutoTuner.step(
            state: tunerState,
            snapshots: snapshots,
            draws: draws
        )
        guard nextTuner != tunerState || !actions.isEmpty else { return }

        self.tunerState = nextTuner
        store.saveTunerState(nextTuner)

        let analytics = purchaseAnalytics
        for action in actions {
            let entry = EvolutionJournalEntry(
                action: action.kind,
                fromVersion: action.fromVersion,
                toVersion: action.toVersion,
                summary: "第 \(action.issue) 期：" + action.summary,
                livePurchasedBets: analytics.totalPurchasedBets,
                avgAntiCrowdingScore: analytics.totalPurchasedTickets > 0 ? analytics.avgAntiCrowdingScore : nil,
                deviceName: currentDeviceName
            )
            journal.insert(entry, at: 0)
            showToast(action.kind == .autoRollback ? "触发安全熔断：已自动回滚至均匀权重" : "自动调权更新：\(action.toVersion)")
            if action.shouldNotify && config.notificationsEnabled {
                let id = "ssq_tuner_\(action.issue)_\(action.toVersion)"
                let title = action.kind == .autoRollback ? "SSQQuant 自动熔断回滚" : "SSQQuant 自动调权通知"
                Task {
                    await NotificationManager.postImmediateNotification(id: id, title: title, body: entry.summary)
                }
            }
        }
        if !actions.isEmpty {
            store.saveJournal(journal)
            triggerAutoCloudSyncIfEnabled()
        }

        // 因子层 Walk-Forward：每累计 30 个新结算期自动审计一次
        if nextTuner.settledIssuesCount - nextTuner.lastAutoWalkForwardSettledCount >= 30 {
            self.tunerState.lastAutoWalkForwardSettledCount = nextTuner.settledIssuesCount
            store.saveTunerState(self.tunerState)
            runAutoFactorWalkForward()
        }
    }

    private func runAutoFactorWalkForward() {
        let currentDraws = draws
        let policy = activePolicy
        let algo = config.algorithm
        Task.detached(priority: .utility) { [weak self] in
            let report = WalkForwardBacktest.run(
                history: currentDraws,
                currentPolicy: policy,
                evaluationWindow: 500,
                algorithm: algo
            )
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.backtestReport = report
                if report.gateEvaluation.shouldRecommendUpgrade {
                    self.applyCandidatePolicy(report.recommendedCandidatePolicy)
                } else if report.gateEvaluation.shouldTriggerCircuitBreaker,
                          let prevStable = self.policies.dropLast().last {
                    self.rollbackPolicy(to: prevStable)
                }
            }
        }
    }

    // MARK: - 免费双轨云端保险库同步

    public func buildVaultSnapshot() -> VaultSnapshot {
        VaultSnapshot(
            schemaVersion: 3,
            updatedAt: Date(),
            deviceName: currentDeviceName,
            tickets: savedTickets,
            policies: policies,
            activePolicyID: activePolicy.id,
            budgetConfig: config.budgetConfig,
            journal: journal,
            snapshots: snapshots,
            tunerState: tunerState,
            shadowArena: shadowArena
        )
    }

    public func applyMergedVault(_ merged: VaultSnapshot) {
        self.savedTickets = merged.tickets
        self.policies = merged.policies.isEmpty ? [.initial] : merged.policies
        if let aid = merged.activePolicyID,
           let matched = self.policies.first(where: { $0.id == aid }) {
            self.activePolicy = matched
        } else {
            self.activePolicy = self.policies.last ?? .initial
        }
        self.config.activePolicyID = self.activePolicy.id
        self.config.budgetConfig = merged.budgetConfig
        self.journal = merged.journal
        self.snapshots = merged.snapshots
        self.tunerState = merged.tunerState
        if let mergedArena = merged.shadowArena {
            self.shadowArena = mergedArena
            store.saveShadowArena(mergedArena)
        }

        autoVerifySavedTickets()
        store.saveTickets(self.savedTickets)
        store.savePolicies(self.policies)
        store.saveJournal(self.journal)
        store.saveSnapshots(self.snapshots)
        store.saveTunerState(self.tunerState)
        store.saveConfig(self.config)
        recomputeAllEngines()
    }

    public func syncCloudVault(manual: Bool) async {
        guard !isCloudSyncing else { return }
        let token = (KeychainHelper.load() ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let repoConfig = CloudRepoConfig(
            owner: config.cloudRepoOwner,
            repo: config.cloudRepoName,
            filePath: config.cloudFilePath
        )
        guard repoConfig.isConfigured, !token.isEmpty else {
            if manual {
                showToast("请先点击「配置私有库」填入仓库与 PAT")
            }
            return
        }

        isCloudSyncing = true
        defer { isCloudSyncing = false }

        do {
            let outcome = try await cloudService.sync(
                local: buildVaultSnapshot(),
                config: repoConfig,
                token: token
            )
            applyMergedVault(outcome.merged)
            lastCloudSyncAt = Date()
            if manual {
                Haptics.success()
                let activeCount = outcome.merged.tickets.filter { !$0.isDeleted }.count
                showToast("云端同步完成：\(activeCount) 条记录，策略 \(activePolicy.versionTag)")
            }
        } catch {
            if manual {
                showToast(error.localizedDescription)
            }
        }
    }

    public func importVaultData(_ data: Data) {
        do {
            let remote = try VaultSnapshot.makeDecoder().decode(VaultSnapshot.self, from: data)
            let merged = VaultMerger.merge(
                local: buildVaultSnapshot(),
                remote: remote,
                deviceName: currentDeviceName
            )
            applyMergedVault(merged)
            Haptics.success()
            let activeCount = merged.tickets.filter { !$0.isDeleted }.count
            showToast("已从文件合并：\(activeCount) 条选号、\(merged.policies.count) 个策略版本")
        } catch {
            showToast("导入失败：请确认选择的是 SSQQuantVault.json")
        }
    }

    private func triggerAutoCloudSyncIfEnabled() {
        guard config.autoCloudSyncEnabled, hasCloudTokenConfigured else { return }
        Task { [weak self] in
            await self?.syncCloudVault(manual: false)
        }
    }

    // MARK: - App 内一键检查无线更新（AltStore OTA）

    public func checkForAppUpdate(silent: Bool) async {
        guard !isCheckingUpdate else { return }
        isCheckingUpdate = true
        defer { isCheckingUpdate = false }

        do {
            let info = try await updateService.checkLatest(mirrorPrefix: config.updateMirrorPrefix)
            self.availableUpdate = info
            if let info {
                self.updateBannerDismissed = false
                if !silent {
                    Haptics.success()
                    showToast("发现新版本 v\(info.version) (Build \(info.buildVersion))")
                }
            } else if !silent {
                showToast("当前已是最新版本")
            }
        } catch {
            if !silent {
                showToast(error.localizedDescription)
            }
        }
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
        let top = optimalResult?.ticket ?? topPickTicket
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
