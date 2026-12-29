import Foundation
import SSQCore

public struct WidgetSharedSnapshot: Codable, Sendable {
    public let updatedAt: Date
    public let latestDraw: DrawRecord?
    public let nextIssue: String
    public let topRecommended: RecommendedTicket?
    public let totalDrawsCount: Int
    public let activePolicyVersion: String
}

/// 原子持久化管理器（支持主 App 与 Widget App Group 共享 + HTML 旧版 JSON 迁移）
public final class LocalStore: Sendable {
    public static let appGroupID = "group.com.personal.ssqquant"
    private static let drawsFileName = "ssq_draws_v2.json"
    private static let ticketsFileName = "ssq_tickets_v2.json"
    private static let policiesFileName = "ssq_policies_v2.json"
    private static let configFileName = "ssq_config_v2.json"
    private static let journalFileName = "ssq_journal_v2.json"
    private static let snapshotsFileName = "ssq_snapshots_v2.json"
    private static let tunerFileName = "ssq_tuner_v2.json"
    private static let shadowArenaFileName = "ssq_shadow_arena_v1.json"
    private static let widgetSnapshotName = "widget_snapshot.json"

    public struct AppConfig: Codable, Sendable, Equatable {
        public var preferredSource: FetchSourceKind
        public var mirrorURL: String
        public var algorithm: OptimizationAlgorithm
        public var themeMode: ThemeModePreference
        public var budgetConfig: MonthlyBudgetConfig
        public var notificationsEnabled: Bool
        public var activePolicyID: UUID?
        public var cloudRepoOwner: String
        public var cloudRepoName: String
        public var cloudFilePath: String
        public var autoCloudSyncEnabled: Bool
        public var updateMirrorPrefix: String
        public var preferredSideloadStore: SideloadStorePreference

        private enum CodingKeys: String, CodingKey {
            case preferredSource
            case mirrorURL
            case algorithm
            case themeMode
            case budgetConfig
            case notificationsEnabled
            case activePolicyID
            case cloudRepoOwner
            case cloudRepoName
            case cloudFilePath
            case autoCloudSyncEnabled
            case updateMirrorPrefix
            case preferredSideloadStore
        }

        public init(
            preferredSource: FetchSourceKind = .direct500,
            mirrorURL: String = "",
            algorithm: OptimizationAlgorithm = .regularizedHedge,
            themeMode: ThemeModePreference = .system,
            budgetConfig: MonthlyBudgetConfig = MonthlyBudgetConfig(monthlyLimitYuan: 200),
            notificationsEnabled: Bool = false,
            activePolicyID: UUID? = nil,
            cloudRepoOwner: String = "659195803guo",
            cloudRepoName: String = "caipiao-vault",
            cloudFilePath: String = "vault/ssq_vault.json",
            autoCloudSyncEnabled: Bool = false,
            updateMirrorPrefix: String = "",
            preferredSideloadStore: SideloadStorePreference = .auto
        ) {
            self.preferredSource = preferredSource
            self.mirrorURL = mirrorURL
            self.algorithm = algorithm
            self.themeMode = themeMode
            self.budgetConfig = budgetConfig
            self.notificationsEnabled = notificationsEnabled
            self.activePolicyID = activePolicyID
            self.cloudRepoOwner = cloudRepoOwner
            self.cloudRepoName = cloudRepoName
            self.cloudFilePath = cloudFilePath
            self.autoCloudSyncEnabled = autoCloudSyncEnabled
            self.updateMirrorPrefix = updateMirrorPrefix
            self.preferredSideloadStore = preferredSideloadStore
        }

        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            self.preferredSource = try c.decodeIfPresent(FetchSourceKind.self, forKey: .preferredSource) ?? .direct500
            self.mirrorURL = try c.decodeIfPresent(String.self, forKey: .mirrorURL) ?? ""
            self.algorithm = try c.decodeIfPresent(OptimizationAlgorithm.self, forKey: .algorithm) ?? .regularizedHedge
            self.themeMode = try c.decodeIfPresent(ThemeModePreference.self, forKey: .themeMode) ?? .system
            self.budgetConfig = try c.decodeIfPresent(MonthlyBudgetConfig.self, forKey: .budgetConfig) ?? MonthlyBudgetConfig(monthlyLimitYuan: 200)
            self.notificationsEnabled = try c.decodeIfPresent(Bool.self, forKey: .notificationsEnabled) ?? false
            self.activePolicyID = try c.decodeIfPresent(UUID.self, forKey: .activePolicyID)
            self.cloudRepoOwner = try c.decodeIfPresent(String.self, forKey: .cloudRepoOwner) ?? "659195803guo"
            self.cloudRepoName = try c.decodeIfPresent(String.self, forKey: .cloudRepoName) ?? "caipiao-vault"
            self.cloudFilePath = try c.decodeIfPresent(String.self, forKey: .cloudFilePath) ?? "vault/ssq_vault.json"
            self.autoCloudSyncEnabled = try c.decodeIfPresent(Bool.self, forKey: .autoCloudSyncEnabled) ?? false
            self.updateMirrorPrefix = try c.decodeIfPresent(String.self, forKey: .updateMirrorPrefix) ?? ""
            self.preferredSideloadStore = try c.decodeIfPresent(SideloadStorePreference.self, forKey: .preferredSideloadStore) ?? .auto
        }
    }

    private let baseDirectory: URL
    private let sharedDirectory: URL?

    public static func resolvedAppGroupURLs() -> [URL] {
        let fm = FileManager.default
        var candidateIDs: [String] = []
        if let altGroups = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] {
            candidateIDs.append(contentsOf: altGroups)
        }
        if !candidateIDs.contains(Self.appGroupID) {
            candidateIDs.append(Self.appGroupID)
        }
        return candidateIDs.compactMap { fm.containerURL(forSecurityApplicationGroupIdentifier: $0) }
    }

    public init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        self.baseDirectory = docs.appendingPathComponent("SSQQuant", isDirectory: true)
        try? FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
        self.sharedDirectory = Self.resolvedAppGroupURLs().first
    }

    public func loadDrawsWithSeedFallback() -> [DrawRecord] {
        if let local: [DrawRecord] = readJSON(Self.drawsFileName, from: baseDirectory), !local.isEmpty {
            return DrawRecord.applyHysteresisStates(to: local, descending: true)
        }
        if let seedURL = Bundle.main.url(forResource: "SSQSeedData", withExtension: "json"),
           let data = try? Data(contentsOf: seedURL) {
            let parsed = HistoryParser.parseJSON(HistoryParser.decodeData(data))
            if !parsed.isEmpty {
                saveDraws(parsed)
                return parsed
            }
        }
        let fallback = [
            DrawRecord(issue: "2026143", date: "2026-12-13", reds: [7, 15, 17, 21, 27, 30], blue: 14, poolAmount: 1_264_834_671),
            DrawRecord(issue: "2026142", date: "2026-12-10", reds: [1, 3, 5, 15, 21, 22], blue: 8, poolAmount: 1_236_129_561)
        ]
        return DrawRecord.applyHysteresisStates(to: fallback, descending: true)
    }

    public func saveDraws(_ draws: [DrawRecord]) {
        writeJSON(draws, fileName: Self.drawsFileName, to: baseDirectory)
    }

    public func loadTickets() -> [SavedTicket] {
        readJSON(Self.ticketsFileName, from: baseDirectory) ?? []
    }

    public func saveTickets(_ tickets: [SavedTicket]) {
        writeJSON(tickets, fileName: Self.ticketsFileName, to: baseDirectory)
    }

    public func loadPolicies() -> [PolicyVersion] {
        let loaded: [PolicyVersion] = readJSON(Self.policiesFileName, from: baseDirectory) ?? []
        return loaded.isEmpty ? [.initial] : loaded
    }

    public func savePolicies(_ policies: [PolicyVersion]) {
        writeJSON(policies, fileName: Self.policiesFileName, to: baseDirectory)
    }

    public func loadConfig() -> AppConfig {
        readJSON(Self.configFileName, from: baseDirectory) ?? AppConfig()
    }

    public func saveConfig(_ config: AppConfig) {
        writeJSON(config, fileName: Self.configFileName, to: baseDirectory)
    }

    public func loadJournal() -> [EvolutionJournalEntry] {
        readJSON(Self.journalFileName, from: baseDirectory) ?? []
    }

    public func saveJournal(_ journal: [EvolutionJournalEntry]) {
        writeJSON(journal, fileName: Self.journalFileName, to: baseDirectory)
    }

    public func loadSnapshots() -> [RecommendationSnapshot] {
        readJSON(Self.snapshotsFileName, from: baseDirectory) ?? []
    }

    public func saveSnapshots(_ snapshots: [RecommendationSnapshot]) {
        writeJSON(snapshots, fileName: Self.snapshotsFileName, to: baseDirectory)
    }

    public func loadTunerState() -> AutoTunerState {
        readJSON(Self.tunerFileName, from: baseDirectory) ?? .initial
    }

    public func saveTunerState(_ state: AutoTunerState) {
        writeJSON(state, fileName: Self.tunerFileName, to: baseDirectory)
    }

    public func loadShadowArena() -> ShadowArenaState {
        readJSON(Self.shadowArenaFileName, from: baseDirectory) ?? .initial
    }

    public func saveShadowArena(_ state: ShadowArenaState) {
        writeJSON(state, fileName: Self.shadowArenaFileName, to: baseDirectory)
    }

    public func writeWidgetSnapshot(_ snapshot: WidgetSharedSnapshot) {
        if let sharedDirectory {
            writeJSON(snapshot, fileName: Self.widgetSnapshotName, to: sharedDirectory)
        }
        writeJSON(snapshot, fileName: Self.widgetSnapshotName, to: baseDirectory)
    }

    public static func readWidgetSnapshot() -> WidgetSharedSnapshot? {
        for groupURL in resolvedAppGroupURLs() {
            let fileURL = groupURL.appendingPathComponent(widgetSnapshotName)
            if let data = try? Data(contentsOf: fileURL),
               let decoded = try? JSONDecoder().decode(WidgetSharedSnapshot.self, from: data) {
                return decoded
            }
        }
        return nil
    }

    private func readJSON<T: Decodable>(_ fileName: String, from dir: URL) -> T? {
        let url = dir.appendingPathComponent(fileName)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    private func writeJSON<T: Encodable>(_ value: T, fileName: String, to dir: URL) {
        let url = dir.appendingPathComponent(fileName)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        if let data = try? encoder.encode(value) {
            try? data.write(to: url, options: [.atomic])
        }
    }
}
