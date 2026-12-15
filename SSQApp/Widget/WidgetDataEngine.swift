import Foundation
import WidgetKit
import AppIntents
import SSQCore

/// 与主 App `LocalStore.WidgetSharedSnapshot` 完全对齐的 JSON 结构，用于读取 App Group 共享数据
struct WidgetSharedSnapshot: Codable, Sendable {
    let updatedAt: Date
    let latestDraw: DrawRecord?
    let nextIssue: String
    let topRecommended: RecommendedTicket?
    let totalDrawsCount: Int
    let activePolicyVersion: String
}

/// 桌面小组件轻量渲染快照（兼顾 0ms placeholder 预览与自给自足计算）
struct SSQWidgetDisplayData: Codable, Sendable {
    let updatedAt: Date
    let latestDraw: DrawRecord?
    let nextIssue: String
    let recommendedReds: [UInt8]
    let recommendedBlue: UInt8
    let antiCrowdingScore: Double
    let totalDrawsCount: Int
    let activePolicyVersion: String

    init(from shared: WidgetSharedSnapshot) {
        self.updatedAt = shared.updatedAt
        self.latestDraw = shared.latestDraw
        self.nextIssue = shared.nextIssue
        self.recommendedReds = shared.topRecommended?.reds ?? [6, 11, 13, 14, 30, 33]
        self.recommendedBlue = shared.topRecommended?.blue ?? 11
        self.antiCrowdingScore = shared.topRecommended?.antiCrowdingScore ?? 88.0
        self.totalDrawsCount = shared.totalDrawsCount
        self.activePolicyVersion = shared.activePolicyVersion
    }

    init(
        updatedAt: Date,
        latestDraw: DrawRecord?,
        nextIssue: String,
        recommendedReds: [UInt8],
        recommendedBlue: UInt8,
        antiCrowdingScore: Double,
        totalDrawsCount: Int,
        activePolicyVersion: String
    ) {
        self.updatedAt = updatedAt
        self.latestDraw = latestDraw
        self.nextIssue = nextIssue
        self.recommendedReds = recommendedReds.sorted()
        self.recommendedBlue = recommendedBlue
        self.antiCrowdingScore = antiCrowdingScore
        self.totalDrawsCount = totalDrawsCount
        self.activePolicyVersion = activePolicyVersion
    }
}

/// 双通道小组件数据引擎：优先读取 App Group 共享容器，受免费签名限制无法读写时自动降级为内置全量历史 + 独立国内联网计算
enum WidgetDataEngine {
    static let widgetKind = "SSQQuantWidget"
    private static let appGroupID = "group.com.personal.ssqquant"
    private static let sharedSnapshotFile = "widget_snapshot.json"
    private static let selfSnapshotFile = "widget_self_snapshot_v2.json"
    private static let drawsCacheFile = "widget_draws_cache_v2.json"
    private static let lastShuffleTimestampKey = "ssq_widget_last_shuffle_ts"

    /// 零耗时预览兜底数据，确保小组件列表预览与初次加载永不空白
    static let fallbackDisplay = SSQWidgetDisplayData(
        updatedAt: Date(),
        latestDraw: DrawRecord(
            issue: "2026143",
            date: "2026-12-13",
            reds: [7, 15, 17, 21, 27, 30],
            blue: 14,
            poolAmount: 1_264_834_671,
            isSpecialProvisionActive: false
        ),
        nextIssue: "2026144",
        recommendedReds: [6, 11, 13, 14, 30, 33],
        recommendedBlue: 11,
        antiCrowdingScore: 88,
        totalDrawsCount: 3540,
        activePolicyVersion: "v1.0"
    )

    /// 同步快速读取当前最合适的数据快照（用于 `getSnapshot`，毫秒级返回）
    static func loadFastSnapshot() -> SSQWidgetDisplayData {
        let groupSnap = readAppGroupSnapshot().map { SSQWidgetDisplayData(from: $0) }
        let selfSnap = readSelfSnapshot()

        switch (groupSnap, selfSnap) {
        case (.some(let g), .some(let s)):
            return g.updatedAt >= s.updatedAt ? g : s
        case (.some(let g), .none):
            return g
        case (.none, .some(let s)):
            return s
        case (.none, .none):
            let draws = loadSeedOrCachedDraws()
            if let latest = draws.first {
                let nextIssue = nextIssueString(after: latest.issue)
                return SSQWidgetDisplayData(
                    updatedAt: Date(),
                    latestDraw: latest,
                    nextIssue: nextIssue,
                    recommendedReds: fallbackDisplay.recommendedReds,
                    recommendedBlue: fallbackDisplay.recommendedBlue,
                    antiCrowdingScore: fallbackDisplay.antiCrowdingScore,
                    totalDrawsCount: draws.count,
                    activePolicyVersion: "v1.0"
                )
            }
            return fallbackDisplay
        }
    }

    /// 异步拉取最新开奖并生成下期推荐（用于 `getTimeline` 与桌面直点刷新按钮）
    static func loadLatestForTimeline(forceNetworkAndShuffle: Bool) async -> SSQWidgetDisplayData {
        // 点击刷新按钮后 WidgetKit 会立即触发一次 getTimeline，15 秒内直接返回刚刚算好的结果，防止被被动刷新覆盖
        if !forceNetworkAndShuffle {
            let lastTap = UserDefaults.standard.double(forKey: lastShuffleTimestampKey)
            if lastTap > 0 && Date().timeIntervalSince1970 - lastTap < 15.0,
               let cachedSelf = readSelfSnapshot() {
                return cachedSelf
            }
        }

        let groupSnap = readAppGroupSnapshot()
        var draws = loadSeedOrCachedDraws()

        // 尝试端侧直连抓取最新开奖（6 秒超时；离线或偶发波动时静默保留本地全量历史）
        let fetcher = DirectFetcher(timeoutSeconds: 6)
        if let fetched = try? await fetcher.syncLatest(preferredSource: .direct500), !fetched.draws.isEmpty {
            draws = mergeDraws(existing: draws, incoming: fetched.draws)
            saveCachedDraws(draws)
        }

        let latestLocal = draws.first
        let latestGroupIssue = groupSnap?.latestDraw?.issue ?? ""
        let latestLocalIssue = latestLocal?.issue ?? ""

        // 被动定时刷新且主 App 共享数据不旧于本地抓取时，优先尊重主 App 的策略与当前推荐
        if !forceNetworkAndShuffle,
           let g = groupSnap,
           g.topRecommended != nil,
           !latestGroupIssue.isEmpty,
           latestGroupIssue >= latestLocalIssue {
            return SSQWidgetDisplayData(from: g)
        }

        guard !draws.isEmpty else {
            return groupSnap.map { SSQWidgetDisplayData(from: $0) } ?? fallbackDisplay
        }

        let nextIssue = nextIssueString(after: latestLocalIssue)
        let state = WalkForwardBacktest.buildLatestCausalState(from: draws)
        let isSpecial = latestLocal?.isSpecialProvisionActive ?? false

        let seed: UInt64
        if forceNetworkAndShuffle {
            seed = UInt64.random(in: 1...UInt64.max)
        } else {
            let numericIssue = UInt64(Int(latestLocalIssue) ?? 2026143)
            seed = numericIssue ^ 0x5551_2026
        }

        let tickets = TicketOptimizer.generateTickets(
            state: state,
            policy: .initial,
            style: .compositeOptimal,
            isSpecialProvisionActive: isSpecial,
            topK: 5,
            seed: seed
        )

        // 若手动点击换一注且恰好与上一次相同，从 Top-5 中切下一注备选高分组合
        let chosen: RecommendedTicket?
        if forceNetworkAndShuffle,
           let prev = readSelfSnapshot(),
           let first = tickets.first,
           first.reds == prev.recommendedReds && first.blue == prev.recommendedBlue,
           tickets.count > 1 {
            chosen = tickets[1]
        } else {
            chosen = tickets.first
        }

        let display = SSQWidgetDisplayData(
            updatedAt: Date(),
            latestDraw: latestLocal,
            nextIssue: nextIssue,
            recommendedReds: chosen?.reds ?? fallbackDisplay.recommendedReds,
            recommendedBlue: chosen?.blue ?? fallbackDisplay.recommendedBlue,
            antiCrowdingScore: chosen?.antiCrowdingScore ?? 88.0,
            totalDrawsCount: draws.count,
            activePolicyVersion: groupSnap?.activePolicyVersion ?? "v1.0"
        )
        saveSelfSnapshot(display)
        return display
    }

    static func markShuffledNow() {
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: lastShuffleTimestampKey)
    }

    // MARK: - Private Storage Helpers

    private static func nextIssueString(after issue: String) -> String {
        if let num = Int(issue), num > 0 {
            return String(num + 1)
        }
        return "下期"
    }

    private static func readAppGroupSnapshot() -> WidgetSharedSnapshot? {
        let fm = FileManager.default
        var candidateIDs: [String] = []
        if let altGroups = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] {
            candidateIDs.append(contentsOf: altGroups)
        }
        if !candidateIDs.contains(appGroupID) {
            candidateIDs.append(appGroupID)
        }
        for groupID in candidateIDs {
            if let groupURL = fm.containerURL(forSecurityApplicationGroupIdentifier: groupID) {
                let fileURL = groupURL.appendingPathComponent(sharedSnapshotFile)
                if let data = try? Data(contentsOf: fileURL),
                   let decoded = try? JSONDecoder().decode(WidgetSharedSnapshot.self, from: data) {
                    return decoded
                }
            }
        }
        return nil
    }

    private static func cacheDirectory() -> URL {
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let sub = dir.appendingPathComponent("SSQWidget", isDirectory: true)
        try? FileManager.default.createDirectory(at: sub, withIntermediateDirectories: true)
        return sub
    }

    private static func readSelfSnapshot() -> SSQWidgetDisplayData? {
        let url = cacheDirectory().appendingPathComponent(selfSnapshotFile)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(SSQWidgetDisplayData.self, from: data)
    }

    private static func saveSelfSnapshot(_ snap: SSQWidgetDisplayData) {
        let url = cacheDirectory().appendingPathComponent(selfSnapshotFile)
        if let data = try? JSONEncoder().encode(snap) {
            try? data.write(to: url, options: [.atomic])
        }
    }

    private static func loadSeedOrCachedDraws() -> [DrawRecord] {
        let cacheURL = cacheDirectory().appendingPathComponent(drawsCacheFile)
        if let data = try? Data(contentsOf: cacheURL),
           let cached = try? JSONDecoder().decode([DrawRecord].self, from: data),
           !cached.isEmpty {
            return DrawRecord.applyHysteresisStates(to: cached, descending: true)
        }
        if let seedURL = Bundle.main.url(forResource: "SSQSeedData", withExtension: "json"),
           let data = try? Data(contentsOf: seedURL) {
            let parsed = HistoryParser.parseJSON(HistoryParser.decodeData(data))
            if !parsed.isEmpty {
                return DrawRecord.applyHysteresisStates(to: parsed, descending: true)
            }
        }
        if let fallbackLatest = fallbackDisplay.latestDraw {
            return [fallbackLatest]
        }
        return []
    }

    private static func saveCachedDraws(_ draws: [DrawRecord]) {
        let url = cacheDirectory().appendingPathComponent(drawsCacheFile)
        if let data = try? JSONEncoder().encode(draws) {
            try? data.write(to: url, options: [.atomic])
        }
    }

    private static func mergeDraws(existing: [DrawRecord], incoming: [DrawRecord]) -> [DrawRecord] {
        var map: [String: DrawRecord] = [:]
        for d in existing where d.isValid { map[d.issue] = d }
        for d in incoming where d.isValid { map[d.issue] = d }
        return DrawRecord.applyHysteresisStates(to: Array(map.values), descending: true)
    }
}

/// iOS 17+ 桌面交互意图：轻点刷新按钮直接同步最新开奖并切换下一注高 EV 推荐
struct RefreshSSQWidgetIntent: AppIntent {
    static var title: LocalizedStringResource = "刷新双色球推荐"
    static var description = IntentDescription("同步最新开奖并切换下一注最优推荐")

    func perform() async throws -> some IntentResult {
        _ = await WidgetDataEngine.loadLatestForTimeline(forceNetworkAndShuffle: true)
        WidgetDataEngine.markShuffledNow()
        WidgetCenter.shared.reloadTimelines(ofKind: WidgetDataEngine.widgetKind)
        return .result()
    }
}
