import Foundation

public enum TunerRegimeState: String, Codable, Sendable, Equatable {
    case burnInUniform = "冷启动均匀锁定"
    case nullLockedUniform = "门控均匀锁定"
    case activeWeighted = "e-BH 激活加权"
    case circuitBreakerRollback = "熔断回滚"
    case cooldownUniform = "熔断冷却期"
}

public struct TunerStepRecord: Codable, Sendable, Equatable, Identifiable {
    public let id: UUID
    public let issue: String
    public let processedAt: Date
    public let state: TunerRegimeState
    public let weights: [String: Double]
    public let maxUpwardE: Double
    public let maxDownwardE: Double
    public let maxCUSUM: Double
    public let redBSS: Double
    public let note: String

    public init(
        id: UUID = UUID(),
        issue: String,
        processedAt: Date = Date(),
        state: TunerRegimeState,
        weights: [String: Double],
        maxUpwardE: Double,
        maxDownwardE: Double,
        maxCUSUM: Double,
        redBSS: Double,
        note: String
    ) {
        self.id = id
        self.issue = issue
        self.processedAt = processedAt
        self.state = state
        self.weights = weights
        self.maxUpwardE = maxUpwardE
        self.maxDownwardE = maxDownwardE
        self.maxCUSUM = maxCUSUM
        self.redBSS = redBSS
        self.note = note
    }
}

public struct AutoTunerAction: Codable, Sendable, Equatable {
    public let kind: EvolutionAction
    public let fromVersion: String
    public let toVersion: String
    public let issue: String
    public let summary: String
    public let shouldNotify: Bool

    public init(
        kind: EvolutionAction,
        fromVersion: String,
        toVersion: String,
        issue: String,
        summary: String,
        shouldNotify: Bool = true
    ) {
        self.kind = kind
        self.fromVersion = fromVersion
        self.toVersion = toVersion
        self.issue = issue
        self.summary = summary
        self.shouldNotify = shouldNotify
    }
}

public struct AutoTunerState: Codable, Sendable, Equatable {
    public var versionTag: String
    public var regimeState: TunerRegimeState
    public var styleWeights: [String: Double]
    public var temperatureScale: Double
    public var tEffective: Int
    public var settledIssuesCount: Int
    public var cooldownLeft: Int
    public var processedIssues: [String]
    public var eUp: [String: EProcessState]
    public var eDown: [String: EProcessState]
    public var csDiff: [String: PrPlEBState]
    public var cusumDown: [String: Double]
    public var sumD: [String: Double]
    public var sumDSq: [String: Double]
    public var eBrierDown: EProcessState
    public var recentRedBSS: [Double]
    public var eUserPickUp: EProcessState
    public var eUserPickDown: EProcessState
    public var csUserPick: PrPlEBState
    public var lastAutoWalkForwardSettledCount: Int
    public var history: [TunerStepRecord]

    public static let uniformWeightsMap: [String: Double] = Dictionary(
        uniqueKeysWithValues: RecommendationStyle.legacyStyles.map { ($0.rawValue, 0.25) }
    )

    public init(
        versionTag: String = "t1.0",
        regimeState: TunerRegimeState = .burnInUniform,
        styleWeights: [String: Double] = AutoTunerState.uniformWeightsMap,
        temperatureScale: Double = 1.0,
        tEffective: Int = 0,
        settledIssuesCount: Int = 0,
        cooldownLeft: Int = 0,
        processedIssues: [String] = [],
        eUp: [String: EProcessState]? = nil,
        eDown: [String: EProcessState]? = nil,
        csDiff: [String: PrPlEBState]? = nil,
        cusumDown: [String: Double]? = nil,
        sumD: [String: Double]? = nil,
        sumDSq: [String: Double]? = nil,
        eBrierDown: EProcessState = EProcessState(m0: 0.5, priorVar: 0.01, method: .ons, direction: -1.0),
        recentRedBSS: [Double] = [],
        eUserPickUp: EProcessState = EProcessState(m0: 0.5, priorVar: 0.01, method: .ons, direction: 1.0),
        eUserPickDown: EProcessState = EProcessState(m0: 0.5, priorVar: 0.01, method: .ons, direction: -1.0),
        csUserPick: PrPlEBState = PrPlEBState(alpha: 0.05, c: 0.5),
        lastAutoWalkForwardSettledCount: Int = 0,
        history: [TunerStepRecord] = []
    ) {
        self.versionTag = versionTag
        self.regimeState = regimeState
        self.styleWeights = styleWeights
        self.temperatureScale = temperatureScale
        self.tEffective = tEffective
        self.settledIssuesCount = settledIssuesCount
        self.cooldownLeft = cooldownLeft
        self.processedIssues = processedIssues

        let defaultUp = Dictionary(uniqueKeysWithValues: RecommendationStyle.legacyStyles.map {
            ($0.rawValue, EProcessState(m0: 0.5, priorVar: AutoTuner.priorVarU, method: .agrapa, direction: 1.0))
        })
        let defaultDn = Dictionary(uniqueKeysWithValues: RecommendationStyle.legacyStyles.map {
            ($0.rawValue, EProcessState(m0: 0.5, priorVar: AutoTuner.priorVarU, method: .agrapa, direction: -1.0))
        })
        let defaultCS = Dictionary(uniqueKeysWithValues: RecommendationStyle.legacyStyles.map {
            ($0.rawValue, PrPlEBState(alpha: 0.05, c: 0.5))
        })
        let defaultZero = Dictionary(uniqueKeysWithValues: RecommendationStyle.legacyStyles.map { ($0.rawValue, 0.0) })

        self.eUp = eUp ?? defaultUp
        self.eDown = eDown ?? defaultDn
        self.csDiff = csDiff ?? defaultCS
        self.cusumDown = cusumDown ?? defaultZero
        self.sumD = sumD ?? defaultZero
        self.sumDSq = sumDSq ?? defaultZero
        self.eBrierDown = eBrierDown
        self.recentRedBSS = recentRedBSS
        self.eUserPickUp = eUserPickUp
        self.eUserPickDown = eUserPickDown
        self.csUserPick = csUserPick
        self.lastAutoWalkForwardSettledCount = lastAutoWalkForwardSettledCount
        self.history = history
    }

    public static let initial = AutoTunerState()

    public func weight(for style: RecommendationStyle) -> Double {
        styleWeights[style.rawValue] ?? 0.25
    }
}

/// 全自动门控闭环调权与非对称熔断引擎（严格执行 4 道防线）
public enum AutoTuner {
    public static let burnInDraws: Int = 60
    public static let priorN0: Double = 150.0
    public static let eta0: Double = 0.35
    public static let alphaGate: Double = 0.05
    public static let minWeight: Double = 0.15
    public static let maxWeight: Double = 0.40
    public static let maxStepDelta: Double = 0.05
    public static let cbEThreshold: Double = 10.0
    public static let cbCusumK: Double = 0.25
    public static let cbCusumH: Double = 15.27
    public static let cooldownLength: Int = 30
    public static let priorSigmaD: Double = 0.12
    public static let priorVarU: Double = 0.004

    /// 迭代注水法将权重向量投影到带盒约束的单纯形 {sum=1, minW <= w <= maxW}
    public static func projectBoundedSimplex(
        _ raw: [Double],
        minW: Double = AutoTuner.minWeight,
        maxW: Double = AutoTuner.maxWeight
    ) -> [Double] {
        guard !raw.isEmpty else { return [] }
        let s = max(1e-12, raw.reduce(0.0, +))
        var w = raw.map { $0 / s }
        let tol = 1e-9

        for _ in 0..<50 {
            var clamped = w.map { min(maxW, max(minW, $0)) }
            let err = 1.0 - clamped.reduce(0.0, +)
            if abs(err) < tol {
                return clamped
            }
            let free = (0..<clamped.count).filter { idx in
                (err > 0 && clamped[idx] < maxW - tol) || (err < 0 && clamped[idx] > minW + tol)
            }
            if free.isEmpty { break }
            let delta = err / Double(free.count)
            for idx in free {
                clamped[idx] += delta
            }
            w = clamped
        }
        let finalSum = max(1e-12, w.reduce(0.0, +))
        return w.map { $0 / finalSum }
    }

    public static func nextTunerTag(from current: String) -> String {
        let cleaned = current.trimmingCharacters(in: CharacterSet(charactersIn: "tT"))
        let parts = cleaned.split(separator: ".").compactMap { Int($0) }
        if parts.count == 2 {
            return "t\(parts[0]).\(parts[1] + 1)"
        }
        return "t1.1"
    }

    /// 每次有新开奖时自动按期号升序结算未处理快照；按期号严格幂等
    public static func step(
        state initialState: AutoTunerState,
        snapshots: [RecommendationSnapshot],
        draws: [DrawRecord]
    ) -> (newState: AutoTunerState, actions: [AutoTunerAction]) {
        let drawMap = Dictionary(uniqueKeysWithValues: draws.filter(\.isValid).map { ($0.issue, $0) })
        let processedSet = Set(initialState.processedIssues)

        let pending = snapshots
            .filter { drawMap[$0.targetIssue] != nil && !processedSet.contains($0.targetIssue) }
            .sorted { $0.targetIssue < $1.targetIssue }

        guard !pending.isEmpty else {
            return (initialState, [])
        }

        var state = initialState
        var actions: [AutoTunerAction] = []
        let styles = RecommendationStyle.legacyStyles

        for snap in pending {
            guard let draw = drawMap[snap.targetIssue] else { continue }
            let drawnMask = draw.redMask

            // 1. 机选对照均值与各流派均值（红球命中数）
            let ctrlTickets = snap.controlTickets
            let ctrlMeanRed = meanRedHits(tickets: ctrlTickets, drawnMask: drawnMask)

            var styleMeanRed = [Double](repeating: 0.0, count: styles.count)
            for (idx, style) in styles.enumerated() {
                let sTickets = snap.styleTickets.filter { $0.style == style }
                styleMeanRed[idx] = sTickets.isEmpty
                    ? ctrlMeanRed
                    : meanRedHits(tickets: sTickets, drawnMask: drawnMask)
            }

            // 实买 vs 未选中差
            let purchasedSet = Set(snap.purchasedTicketIDs)
            if !purchasedSet.isEmpty {
                let styleAll = snap.styleTickets
                let picked = styleAll.filter { purchasedSet.contains($0.id) }
                let unpicked = styleAll.filter { !purchasedSet.contains($0.id) }
                if !picked.isEmpty && !unpicked.isEmpty {
                    let pickMean = meanRedHits(tickets: picked, drawnMask: drawnMask)
                    let unpickedMean = meanRedHits(tickets: unpicked, drawnMask: drawnMask)
                    let uPick = ((pickMean - unpickedMean) / 6.0 + 1.0) * 0.5
                    _ = state.eUserPickUp.update(x: uPick)
                    _ = state.eUserPickDown.update(x: uPick)
                    _ = state.csUserPick.update(y: uPick)
                }
            }

            // 2. 33 维红球 Brier 退化监测
            let bssT: Double
            if snap.redProbs.count == 33 {
                let bsRed = SelfOptimizer.redMultiLabelBrier(probs: snap.redProbs, actualRedsOneBased: draw.reds) * 33.0
                bssT = 1.0 - bsRed / (54.0 / 11.0)
            } else {
                bssT = 0.0
            }
            state.recentRedBSS.append(bssT)
            if state.recentRedBSS.count > 60 {
                state.recentRedBSS.removeFirst(state.recentRedBSS.count - 60)
            }
            let uBs = min(1.0, max(0.0, (bssT * (54.0 / 11.0) / 2.0 + 1.0) * 0.5))
            let eBsDownVal = state.eBrierDown.update(x: uBs)

            // 3. 按流派更新严格可预测方差、序贯 e-process 与 Page-CUSUM
            var eUpVals = [Double](repeating: 1.0, count: styles.count)
            var eDownVals = [Double](repeating: 1.0, count: styles.count)
            var sigmaDList = [Double](repeating: priorSigmaD, count: styles.count)

            for (idx, style) in styles.enumerated() {
                let key = style.rawValue
                if state.tEffective >= 20 {
                    let sD = state.sumD[key] ?? 0.0
                    let sD2 = state.sumDSq[key] ?? 0.0
                    let tF = Double(state.tEffective)
                    let varPrev = max(1e-5, (sD2 - (sD * sD) / tF) / (tF - 1.0))
                    sigmaDList[idx] = sqrt((tF * varPrev + 10.0 * priorSigmaD * priorSigmaD) / (tF + 10.0))
                }

                let dK = (styleMeanRed[idx] - ctrlMeanRed) / 6.0
                let uK = (dK + 1.0) * 0.5

                var euState = state.eUp[key] ?? EProcessState(m0: 0.5, priorVar: priorVarU, method: .agrapa, direction: 1.0)
                var edState = state.eDown[key] ?? EProcessState(m0: 0.5, priorVar: priorVarU, method: .agrapa, direction: -1.0)
                var csState = state.csDiff[key] ?? PrPlEBState(alpha: 0.05, c: 0.5)

                eUpVals[idx] = euState.update(x: uK)
                eDownVals[idx] = edState.update(x: uK)
                _ = csState.update(y: uK)

                state.eUp[key] = euState
                state.eDown[key] = edState
                state.csDiff[key] = csState

                let zNeg = -dK / max(sigmaDList[idx], 0.05)
                let prevCusum = state.cusumDown[key] ?? 0.0
                state.cusumDown[key] = max(0.0, prevCusum + zNeg - cbCusumK)
                state.sumD[key] = (state.sumD[key] ?? 0.0) + dK
                state.sumDSq[key] = (state.sumDSq[key] ?? 0.0) + dK * dK
            }

            state.tEffective += 1
            state.settledIssuesCount += 1
            state.processedIssues.append(snap.targetIssue)

            let maxUpE = eUpVals.max() ?? 1.0
            let maxDownE = eDownVals.max() ?? 1.0
            let maxCUSUM = state.cusumDown.values.max() ?? 0.0

            // 4. 最高优先级：非对称双模下行熔断
            let rollingBssBad = state.recentRedBSS.count == 60
                && (state.recentRedBSS.reduce(0.0, +) / 60.0) < -0.02
                && eBsDownVal >= cbEThreshold

            if maxDownE >= cbEThreshold || maxCUSUM >= cbCusumH || rollingBssBad {
                let prevTag = state.versionTag
                let nextTag = nextTunerTag(from: prevTag)
                let wasActive = state.regimeState == .activeWeighted

                state.versionTag = nextTag
                state.regimeState = .circuitBreakerRollback
                state.styleWeights = AutoTunerState.uniformWeightsMap
                state.cooldownLeft = cooldownLength
                state.tEffective = 0
                state.temperatureScale = min(10.0, state.temperatureScale * 1.5)

                for style in styles {
                    let key = style.rawValue
                    state.eUp[key] = EProcessState(m0: 0.5, priorVar: priorVarU, method: .agrapa, direction: 1.0)
                    state.eDown[key] = EProcessState(m0: 0.5, priorVar: priorVarU, method: .agrapa, direction: -1.0)
                    state.cusumDown[key] = 0.0
                    state.sumD[key] = 0.0
                    state.sumDSq[key] = 0.0
                }
                state.eBrierDown = EProcessState(m0: 0.5, priorVar: 0.01, method: .ons, direction: -1.0)

                let note = String(
                    format: "触发下行熔断（E↓=%.2f, CUSUM=%.2f, 温度缩放=%.2f），已重置为均匀权重并进入 %d 期冷却。",
                    maxDownE, maxCUSUM, state.temperatureScale, cooldownLength
                )
                appendHistory(&state, record: TunerStepRecord(
                    issue: snap.targetIssue,
                    state: .circuitBreakerRollback,
                    weights: state.styleWeights,
                    maxUpwardE: maxUpE,
                    maxDownwardE: maxDownE,
                    maxCUSUM: maxCUSUM,
                    redBSS: bssT,
                    note: note
                ))

                actions.append(AutoTunerAction(
                    kind: .autoRollback,
                    fromVersion: prevTag,
                    toVersion: nextTag,
                    issue: snap.targetIssue,
                    summary: note,
                    shouldNotify: wasActive || rollingBssBad
                ))
                continue
            }

            // 5. 冷却期 / 冷启动期 / e-BH 门控调权
            if state.cooldownLeft > 0 {
                state.cooldownLeft -= 1
                state.regimeState = .cooldownUniform
                state.styleWeights = AutoTunerState.uniformWeightsMap
                appendHistory(&state, record: TunerStepRecord(
                    issue: snap.targetIssue,
                    state: .cooldownUniform,
                    weights: state.styleWeights,
                    maxUpwardE: maxUpE,
                    maxDownwardE: maxDownE,
                    maxCUSUM: maxCUSUM,
                    redBSS: bssT,
                    note: "熔断冷却期（剩余 \(state.cooldownLeft) 期），维持均匀权重。"
                ))
            } else if state.tEffective < burnInDraws {
                state.regimeState = .burnInUniform
                state.styleWeights = AutoTunerState.uniformWeightsMap
                appendHistory(&state, record: TunerStepRecord(
                    issue: snap.targetIssue,
                    state: .burnInUniform,
                    weights: state.styleWeights,
                    maxUpwardE: maxUpE,
                    maxDownwardE: maxDownE,
                    maxCUSUM: maxCUSUM,
                    redBSS: bssT,
                    note: "冷启动累积中（\(state.tEffective)/\(burnInDraws) 期），锁定均匀权重。"
                ))
            } else {
                let (_, kStar) = SequentialEvidence.eBH(eValues: eUpVals, alpha: alphaGate)
                if kStar > 0 && eBsDownVal < 5.0 {
                    let prevWeights = styles.map { state.weight(for: $0) }
                    let wasUniform = state.regimeState != .activeWeighted

                    let scores: [Double] = styles.enumerated().map { idx, style in
                        let sD = state.sumD[style.rawValue] ?? 0.0
                        let shrunkMean = sD / (Double(state.tEffective) + priorN0)
                        return eta0 * sqrt(Double(state.tEffective)) * shrunkMean / max(sigmaDList[idx], 0.05)
                    }
                    let maxScore = scores.max() ?? 0.0
                    let rawExp = scores.map { exp($0 - maxScore) }
                    let targetW = projectBoundedSimplex(rawExp, minW: minWeight, maxW: maxWeight)

                    // 限制单期权重步长 <= 0.05 并重新投影
                    let stepBounded = (0..<styles.count).map { idx in
                        let delta = targetW[idx] - prevWeights[idx]
                        let clipped = max(-maxStepDelta, min(maxStepDelta, delta))
                        return prevWeights[idx] + clipped
                    }
                    let nextW = projectBoundedSimplex(stepBounded, minW: minWeight, maxW: maxWeight)

                    var maxDiff = 0.0
                    for (idx, style) in styles.enumerated() {
                        state.styleWeights[style.rawValue] = nextW[idx]
                        maxDiff = max(maxDiff, abs(nextW[idx] - prevWeights[idx]))
                    }
                    state.regimeState = .activeWeighted

                    let note = String(
                        format: "e-BH 拒绝 %d 项（E↑max=%.1f），强先验收缩调权生效。",
                        kStar, maxUpE
                    )
                    appendHistory(&state, record: TunerStepRecord(
                        issue: snap.targetIssue,
                        state: .activeWeighted,
                        weights: state.styleWeights,
                        maxUpwardE: maxUpE,
                        maxDownwardE: maxDownE,
                        maxCUSUM: maxCUSUM,
                        redBSS: bssT,
                        note: note
                    ))

                    if wasUniform || maxDiff > 0.005 {
                        let prevTag = state.versionTag
                        let nextTag = nextTunerTag(from: prevTag)
                        state.versionTag = nextTag
                        actions.append(AutoTunerAction(
                            kind: .autoTune,
                            fromVersion: prevTag,
                            toVersion: nextTag,
                            issue: snap.targetIssue,
                            summary: note,
                            shouldNotify: true
                        ))
                    }
                } else {
                    // 未通过门控：平滑向 0.25 衰减并锁定均匀
                    let prevWeights = styles.map { state.weight(for: $0) }
                    let decayed = prevWeights.map { $0 + 0.10 * (0.25 - $0) }
                    let normalized = projectBoundedSimplex(decayed, minW: 0.25, maxW: 0.25)
                    for (idx, style) in styles.enumerated() {
                        state.styleWeights[style.rawValue] = normalized[idx]
                    }
                    state.regimeState = .nullLockedUniform
                    appendHistory(&state, record: TunerStepRecord(
                        issue: snap.targetIssue,
                        state: .nullLockedUniform,
                        weights: state.styleWeights,
                        maxUpwardE: maxUpE,
                        maxDownwardE: maxDownE,
                        maxCUSUM: maxCUSUM,
                        redBSS: bssT,
                        note: String(format: "e-BH 未通过（E↑max=%.2f < 80），维持均匀权重。", maxUpE)
                    ))
                }
            }
        }

        return (state, actions)
    }

    /// 按闭环状态选择「本期首推」：均匀锁死态纯粹最大化 2026 税后反拥挤 EV；激活态按流派权重 × EV 排序
    public static func selectTopPick(
        from recommendations: [RecommendationStyle: [RecommendedTicket]],
        tunerState: AutoTunerState,
        poolYuan: Double,
        isSpecialProvisionActive: Bool
    ) -> RecommendedTicket? {
        let allTickets = RecommendationStyle.allCases.flatMap { recommendations[$0] ?? [] }
        guard !allTickets.isEmpty else { return nil }

        return allTickets.max { a, b in
            let evA = AntiCrowdingEV.simulateAfterTaxEV(
                antiCrowdingScore: a.antiCrowdingScore,
                poolAmountYuan: poolYuan,
                isSpecialProvisionActive: isSpecialProvisionActive
            ).totalAfterTaxEV
            let evB = AntiCrowdingEV.simulateAfterTaxEV(
                antiCrowdingScore: b.antiCrowdingScore,
                poolAmountYuan: poolYuan,
                isSpecialProvisionActive: isSpecialProvisionActive
            ).totalAfterTaxEV

            if tunerState.regimeState == .activeWeighted {
                let sA = tunerState.weight(for: a.style) * evA
                let sB = tunerState.weight(for: b.style) * evB
                if abs(sA - sB) > 1e-9 { return sA < sB }
            } else {
                if abs(evA - evB) > 1e-9 { return evA < evB }
            }
            return a.antiCrowdingScore < b.antiCrowdingScore
        }
    }

    private static func meanRedHits(tickets: [SnapshotTicket], drawnMask: UInt64) -> Double {
        guard !tickets.isEmpty else { return 0.0 }
        var total = 0
        for t in tickets {
            total += (t.redMask & drawnMask).nonzeroBitCount
        }
        return Double(total) / Double(tickets.count)
    }

    private static func appendHistory(_ state: inout AutoTunerState, record: TunerStepRecord) {
        state.history.insert(record, at: 0)
        if state.history.count > 200 {
            state.history = Array(state.history.prefix(200))
        }
    }
}
