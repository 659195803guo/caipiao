import Foundation

/// 策略演化与双端备份事件类型
public enum EvolutionAction: String, Codable, Sendable, CaseIterable {
    case upgrade = "策略升级"
    case rollback = "安全回滚"
    case macResearch = "电脑端迭代"
    case cloudSync = "云端合并"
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

    public init(
        schemaVersion: Int = 1,
        updatedAt: Date = Date(),
        deviceName: String = "iPhone",
        tickets: [SavedTicket] = [],
        policies: [PolicyVersion] = [.initial],
        activePolicyID: UUID? = PolicyVersion.initial.id,
        budgetConfig: MonthlyBudgetConfig = MonthlyBudgetConfig(),
        journal: [EvolutionJournalEntry] = []
    ) {
        self.schemaVersion = schemaVersion
        self.updatedAt = updatedAt
        self.deviceName = deviceName
        self.tickets = tickets
        self.policies = policies.isEmpty ? [.initial] : policies
        self.activePolicyID = activePolicyID
        self.budgetConfig = budgetConfig
        self.journal = journal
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

        return VaultSnapshot(
            schemaVersion: max(local.schemaVersion, remote.schemaVersion),
            updatedAt: max(local.updatedAt, remote.updatedAt),
            deviceName: deviceName,
            tickets: mergedTickets,
            policies: mergedPolicies,
            activePolicyID: validActiveID,
            budgetConfig: mergedBudget,
            journal: mergedJournal
        )
    }
}
