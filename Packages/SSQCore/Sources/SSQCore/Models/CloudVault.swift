import Foundation

/// 策略演化与双端备份事件类型
public enum EvolutionAction: String, Codable, Sendable, CaseIterable {
    case upgrade = "策略升级"
    case rollback = "安全回滚"
    case macResearch = "电脑端迭代"
    case cloudSync = "云端合并"
    case autoTune = "自动调权"
    case autoRollback = "自动熔断"
    case selfCritique = "逐期迭代"
    case shadowPromotion = "影子晋升"
}

/// 策略升级与实盘归档演进日志（手机 ↔ 云端 ↔ Mac 共用）
public struct EvolutionJournalEntry: Codable, Sendable, Equatable, Identifiable {
    public let id: UUID
    public let createdAt: Date
    public let action: EvolutionAction
    public let fromVersion: String
    public let toVersion: String
    public let summary: String
    public let livePurchasedBets: Int
    public let avgAntiCrowdingScore: Double?
    public let deviceName: String

    public init(
        id: UUID = UUID(),
        createdAt: Date = Date(),
        action: EvolutionAction,
        fromVersion: String,
        toVersion: String,
        summary: String,
        livePurchasedBets: Int = 0,
        avgAntiCrowdingScore: Double? = nil,
        deviceName: String = "iPhone"
    ) {
        self.id = id
        self.createdAt = createdAt
        self.action = action
        self.fromVersion = fromVersion
        self.toVersion = toVersion
        self.summary = summary
        self.livePurchasedBets = livePurchasedBets
        self.avgAntiCrowdingScore = avgAntiCrowdingScore
        self.deviceName = deviceName
    }
}

/// 手机、私有云端与 Mac 电脑端共用的统一保险库快照协议
public struct VaultSnapshot: Codable, Sendable, Equatable {
    public let schemaVersion: Int
    public let updatedAt: Date
    public let deviceName: String
    public let tickets: [SavedTicket]
    public let policies: [PolicyVersion]
    public let activePolicyID: UUID?
    public let budgetConfig: MonthlyBudgetConfig
    public let journal: [EvolutionJournalEntry]
    public let snapshots: [RecommendationSnapshot]
    public let tunerState: AutoTunerState
    public let shadowArena: ShadowArenaState?

    private enum CodingKeys: String, CodingKey {
        case schemaVersion
        case updatedAt
        case deviceName
        case tickets
        case policies
        case activePolicyID
        case budgetConfig
        case journal
        case snapshots
        case tunerState
        case shadowArena
    }

    public init(
        schemaVersion: Int = 3,
        updatedAt: Date = Date(),
        deviceName: String = "iPhone",
        tickets: [SavedTicket] = [],
        policies: [PolicyVersion] = [.initial],
        activePolicyID: UUID? = PolicyVersion.initial.id,
        budgetConfig: MonthlyBudgetConfig = MonthlyBudgetConfig(),
        journal: [EvolutionJournalEntry] = [],
        snapshots: [RecommendationSnapshot] = [],
        tunerState: AutoTunerState = .initial,
        shadowArena: ShadowArenaState? = nil
    ) {
        self.schemaVersion = schemaVersion
        self.updatedAt = updatedAt
        self.deviceName = deviceName
        self.tickets = tickets
        self.policies = policies.isEmpty ? [.initial] : policies
        self.activePolicyID = activePolicyID
        self.budgetConfig = budgetConfig
        self.journal = journal
        self.snapshots = snapshots
        self.tunerState = tunerState
        self.shadowArena = shadowArena
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.schemaVersion = try c.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 1
        self.updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt) ?? Date()
        self.deviceName = try c.decodeIfPresent(String.self, forKey: .deviceName) ?? "iPhone"
        self.tickets = try c.decodeIfPresent([SavedTicket].self, forKey: .tickets) ?? []
        let decodedPolicies = try c.decodeIfPresent([PolicyVersion].self, forKey: .policies) ?? []
        self.policies = decodedPolicies.isEmpty ? [.initial] : decodedPolicies
        self.activePolicyID = try c.decodeIfPresent(UUID.self, forKey: .activePolicyID)
        self.budgetConfig = try c.decodeIfPresent(MonthlyBudgetConfig.self, forKey: .budgetConfig) ?? MonthlyBudgetConfig()
        self.journal = try c.decodeIfPresent([EvolutionJournalEntry].self, forKey: .journal) ?? []
        self.snapshots = try c.decodeIfPresent([RecommendationSnapshot].self, forKey: .snapshots) ?? []
        self.tunerState = try c.decodeIfPresent(AutoTunerState.self, forKey: .tunerState) ?? .initial
        self.shadowArena = try c.decodeIfPresent(ShadowArenaState.self, forKey: .shadowArena)
    }

    public static func makeEncoder() -> JSONEncoder {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        enc.dateEncodingStrategy = .iso8601
        return enc
    }

    public static func makeDecoder() -> JSONDecoder {
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        return dec
    }
}

/// 确定性双向无冲突合并引擎（保留软删除墓碑，按时间戳 LWW 合并）
public enum VaultMerger {
    public static func merge(
        local: VaultSnapshot,
        remote: VaultSnapshot,
        deviceName: String = "SSQQuant"
    ) -> VaultSnapshot {
        // 1. 选号本按 UUID 合并，updatedAt 较新者胜出（保留 isDeleted 墓碑防删除复活）
        var ticketMap: [UUID: SavedTicket] = [:]
        for t in remote.tickets {
            if let existing = ticketMap[t.id] {
                if t.updatedAt >= existing.updatedAt {
                    ticketMap[t.id] = t
                }
            } else {
                ticketMap[t.id] = t
            }
        }
        for t in local.tickets {
            if let existing = ticketMap[t.id] {
                if t.updatedAt >= existing.updatedAt {
                    ticketMap[t.id] = t
                }
            } else {
                ticketMap[t.id] = t
            }
        }
        let mergedTickets = ticketMap.values.sorted {
            if $0.createdAt != $1.createdAt {
                return $0.createdAt > $1.createdAt
            }
            return $0.id.uuidString < $1.id.uuidString
        }

        // 2. 策略版本按 UUID 取并集（保留全部演进历史）
        var policyMap: [UUID: PolicyVersion] = [:]
        for p in remote.policies { policyMap[p.id] = p }
        for p in local.policies { policyMap[p.id] = p }
        var mergedPolicies = policyMap.values.sorted {
            if $0.createdAt != $1.createdAt {
                return $0.createdAt < $1.createdAt
            }
            return $0.versionTag < $1.versionTag
        }
        if mergedPolicies.isEmpty {
            mergedPolicies = [.initial]
        }

        // 3. 演进日志按 UUID 取并集，按时间倒序
        var journalMap: [UUID: EvolutionJournalEntry] = [:]
        for j in remote.journal { journalMap[j.id] = j }
        for j in local.journal { journalMap[j.id] = j }
        let mergedJournal = journalMap.values.sorted {
            if $0.createdAt != $1.createdAt {
                return $0.createdAt > $1.createdAt
            }
            return $0.id.uuidString < $1.id.uuidString
        }

        // 4. 活跃策略与月预算取较新端
        let localIsNewer = local.updatedAt >= remote.updatedAt
        let preferredPolicyID = localIsNewer ? local.activePolicyID : remote.activePolicyID
        let validActiveID: UUID?
        if let pid = preferredPolicyID, mergedPolicies.contains(where: { $0.id == pid }) {
            validActiveID = pid
        } else {
            validActiveID = mergedPolicies.last?.id
        }
        let mergedBudget = localIsNewer ? local.budgetConfig : remote.budgetConfig

        // 5. 每期快照按 targetIssue 合并：已冻结快照绝对优先；同摘要合并实买 ID 集合
        var snapshotMap: [String: RecommendationSnapshot] = [:]
        func mergeSnapshot(_ incoming: RecommendationSnapshot) {
            guard var existing = snapshotMap[incoming.targetIssue] else {
                snapshotMap[incoming.targetIssue] = incoming
                return
            }
            if existing.isFrozen && !incoming.isFrozen {
                return
            }
            if !existing.isFrozen && incoming.isFrozen {
                snapshotMap[incoming.targetIssue] = incoming
                return
            }
            if existing.isFrozen && incoming.isFrozen {
                if existing.snapshotDigest == incoming.snapshotDigest {
                    let unionIDs = Array(Set(existing.purchasedTicketIDs).union(incoming.purchasedTicketIDs))
                        .sorted { $0.uuidString < $1.uuidString }
                    existing.purchasedTicketIDs = unionIDs
                    snapshotMap[incoming.targetIssue] = existing
                } else if incoming.capturedAt > existing.capturedAt {
                    snapshotMap[incoming.targetIssue] = incoming
                }
                return
            }
            if incoming.capturedAt > existing.capturedAt {
                snapshotMap[incoming.targetIssue] = incoming
            }
        }
        for s in remote.snapshots { mergeSnapshot(s) }
        for s in local.snapshots { mergeSnapshot(s) }
        let mergedSnapshots = snapshotMap.values.sorted { $0.targetIssue > $1.targetIssue }

        // 6. AutoTunerState 优先取已结算期数更多的一侧（同数时取较新端）
        let mergedTuner: AutoTunerState
        if local.tunerState.settledIssuesCount != remote.tunerState.settledIssuesCount {
            mergedTuner = local.tunerState.settledIssuesCount > remote.tunerState.settledIssuesCount
                ? local.tunerState
                : remote.tunerState
        } else {
            mergedTuner = localIsNewer ? local.tunerState : remote.tunerState
        }

        // 7. ShadowArenaState 优先取回放+实盘总期数更多的一侧
        let mergedShadowArena: ShadowArenaState?
        switch (local.shadowArena, remote.shadowArena) {
        case (.some(let l), .some(let r)):
            let lScore = (l.isWarmStartCompleted ? l.warmStartDrawCount : 0) + l.liveSettledDraws
            let rScore = (r.isWarmStartCompleted ? r.warmStartDrawCount : 0) + r.liveSettledDraws
            if lScore != rScore {
                mergedShadowArena = lScore > rScore ? l : r
            } else {
                mergedShadowArena = localIsNewer ? l : r
            }
        case (.some(let l), .none):
            mergedShadowArena = l
        case (.none, .some(let r)):
            mergedShadowArena = r
        case (.none, .none):
            mergedShadowArena = nil
        }

        return VaultSnapshot(
            schemaVersion: max(3, max(local.schemaVersion, remote.schemaVersion)),
            updatedAt: max(local.updatedAt, remote.updatedAt),
            deviceName: deviceName,
            tickets: mergedTickets,
            policies: mergedPolicies,
            activePolicyID: validActiveID,
            budgetConfig: mergedBudget,
            journal: mergedJournal,
            snapshots: mergedSnapshots,
            tunerState: mergedTuner,
            shadowArena: mergedShadowArena
        )
    }
}
