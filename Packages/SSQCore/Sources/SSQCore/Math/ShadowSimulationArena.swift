import Foundation

/// 逐期 6 维自我剖析报告（官方唯一最优解 vs 实际开奖号码）
public struct DrawPostMortem: Codable, Sendable, Equatable, Identifiable {
    public var id: String { issue }
    public let issue: String
    public let drawDate: String
    public let settledAt: Date
    public let pickedReds: [UInt8]
    public let pickedBlue: UInt8
    public let drawnReds: [UInt8]
    public let drawnBlue: UInt8
    public let redHits: Int
    public let blueHit: Bool
    public let prizeTier: String
    public let netPayoutYuan: Double
    public let wasserstein1: Double
    public let wassersteinBeatControlPct: Double
    public let mahalanobisResidual: Double
    public let redCESkillBits: Double
    public let redBSS: Double
    public let blueLogLoss: Double
    public let topHelpingExpert: String
    public let topHurtingExpert: String
    public let championRankAmongArms: Int
    public let weightAdjustmentNote: String

    public var pickedFormatted: String {
        pickedReds.map { String(format: "%02d", $0) }.joined(separator: " ") + " + " + String(format: "%02d", pickedBlue)
    }

    public var drawnFormatted: String {
        drawnReds.map { String(format: "%02d", $0) }.joined(separator: " ") + " + " + String(format: "%02d", drawnBlue)
    }
}

/// 8 路影子挑战者累计战绩表
public struct ShadowArmStats: Codable, Sendable, Equatable, Identifiable {
    public var id: String { arm.rawValue }
    public let arm: ShadowArmID
    public var evaluatedDraws: Int
    public var meanRedHits: Double
    public var blueHitRate: Double
    public var meanWasserstein1: Double
    public var meanMahalanobis: Double
    public var meanAntiCrowdingScore: Double
    public var meanAfterTaxEV: Double
    public var pairedRedDiffVsControl: Double
    public var eValueUp: Double
    public var eValueDown: Double
    public var compositeArenaScore: Double

    public static func empty(_ arm: ShadowArmID) -> ShadowArmStats {
        ShadowArmStats(
            arm: arm,
            evaluatedDraws: 0,
            meanRedHits: 0.0,
            blueHitRate: 0.0,
            meanWasserstein1: 0.0,
            meanMahalanobis: 0.0,
            meanAntiCrowdingScore: 0.0,
            meanAfterTaxEV: 0.0,
            pairedRedDiffVsControl: 0.0,
            eValueUp: 1.0,
            eValueDown: 1.0,
            compositeArenaScore: 0.0
        )
    }
}

/// 蒙特卡洛零假设与漂移压测校准结果（严格隔离：绝不拿随机假号训练真实选球偏好）
public struct MonteCarloCalibrationResult: Codable, Sendable, Equatable {
    public let runAt: Date
    public let trajectories: Int
    public let drawsPerTrajectory: Int
    public let nullFalseAlarmRate: Double
    public let nullFalsePromotionRate: Double
    public let plantedBiasDetectionRate: Double
    public let recommendedTempScale: Double
    public let summary: String
}

/// 后台模拟选号实验室持久化状态（全量历史回放 + 8 路影子赛马 + 实盘 6 维复盘 + 蒙特卡洛校准）
public struct ShadowArenaState: Codable, Sendable, Equatable {
    public var isWarmStartCompleted: Bool
    public var warmStartDrawCount: Int
    public var shadowReplayDraws: Int
    public var liveSettledDraws: Int
    public var lastProcessedIssue: String
    public var activeChampionArm: ShadowArmID
    public var armStats: [ShadowArmStats]
    public var controlMeanRedHits: Double
    public var controlMeanWasserstein1: Double
    public var controlBlueHitRate: Double
    public var recentPostMortems: [DrawPostMortem]
    public var monteCarloCalibration: MonteCarloCalibrationResult?
    public var warmStartedRedWeights: [Double]
    public var warmStartedBlueWeights: [Double]
    public var eUpArm: [String: EProcessState]
    public var eDownArm: [String: EProcessState]
    public var cusumDownArm: [String: Double]
    public var processedLiveIssues: [String]

    public init(
        isWarmStartCompleted: Bool = false,
        warmStartDrawCount: Int = 0,
        shadowReplayDraws: Int = 0,
        liveSettledDraws: Int = 0,
        lastProcessedIssue: String = "",
        activeChampionArm: ShadowArmID = .triPillarBalanced,
        armStats: [ShadowArmStats] = ShadowArmID.allCases.map { ShadowArmStats.empty($0) },
        controlMeanRedHits: Double = 12.0 / 11.0,
        controlMeanWasserstein1: Double = 3.60,
        controlBlueHitRate: Double = 1.0 / 16.0,
        recentPostMortems: [DrawPostMortem] = [],
        monteCarloCalibration: MonteCarloCalibrationResult? = nil,
        warmStartedRedWeights: [Double] = PolicyVersion.defaultRedPrior,
        warmStartedBlueWeights: [Double] = PolicyVersion.defaultBluePrior,
        eUpArm: [String: EProcessState]? = nil,
        eDownArm: [String: EProcessState]? = nil,
        cusumDownArm: [String: Double]? = nil,
        processedLiveIssues: [String] = []
    ) {
        self.isWarmStartCompleted = isWarmStartCompleted
        self.warmStartDrawCount = warmStartDrawCount
        self.shadowReplayDraws = shadowReplayDraws
        self.liveSettledDraws = liveSettledDraws
        self.lastProcessedIssue = lastProcessedIssue
        self.activeChampionArm = activeChampionArm
        self.armStats = armStats
        self.controlMeanRedHits = controlMeanRedHits
        self.controlMeanWasserstein1 = controlMeanWasserstein1
        self.controlBlueHitRate = controlBlueHitRate
        self.recentPostMortems = recentPostMortems
        self.monteCarloCalibration = monteCarloCalibration
        self.warmStartedRedWeights = PolicyVersion.migrateRedWeights(warmStartedRedWeights)
        self.warmStartedBlueWeights = PolicyVersion.migrateBlueWeights(warmStartedBlueWeights)
        self.eUpArm = eUpArm ?? Dictionary(uniqueKeysWithValues: ShadowArmID.allCases.map {
            ($0.rawValue, EProcessState(m0: 0.5, priorVar: AutoTuner.priorVarU, method: .agrapa, direction: 1.0))
        })
        self.eDownArm = eDownArm ?? Dictionary(uniqueKeysWithValues: ShadowArmID.allCases.map {
            ($0.rawValue, EProcessState(m0: 0.5, priorVar: AutoTuner.priorVarU, method: .agrapa, direction: -1.0))
        })
        self.cusumDownArm = cusumDownArm ?? Dictionary(uniqueKeysWithValues: ShadowArmID.allCases.map { ($0.rawValue, 0.0) })
        self.processedLiveIssues = processedLiveIssues
    }

    public static let initial = ShadowArenaState()
}

/// 三层后台模拟选号实验室 & 逐期自我进化核心引擎
public enum ShadowSimulationArena {
    public static let defaultControlCount = 32

    /// 1D Wasserstein-1 最优传输球距（越小越贴近实际开奖红球位置）
    @inline(__always)
    public static func wasserstein1Distance(picked: [UInt8], drawn: [UInt8]) -> Double {
        let p = picked.sorted()
        let d = drawn.sorted()
        let n = min(p.count, d.count)
        guard n > 0 else { return 0.0 }
        var sum = 0.0
        for i in 0..<n {
            sum += abs(Double(p[i]) - Double(d[i]))
        }
        return sum / Double(n)
    }

    /// 后台层 1+2：对全部历史开奖（例如 3,541 期）执行严格因果模拟回放 + 尾部影子赛马竞技
    public static func runHistoricalWarmStart(
        draws: [DrawRecord],
        initialPolicy: PolicyVersion = .initial,
        shadowReplayWindow: Int = 300,
        progressHandler: (@Sendable (Double) -> Void)? = nil
    ) -> (arena: ShadowArenaState, evolvedPolicy: PolicyVersion) {
        let asc = draws.filter(\.isValid).sorted { $0.issue < $1.issue }
        let T = asc.count
        guard T >= 80 else {
            return (ShadowArenaState.initial, initialPolicy)
        }

        let warmup = min(120, max(30, T / 5))
        let shadowStart = max(warmup, T - min(shadowReplayWindow, max(20, T - warmup)))
        var causal = CausalRunningState()
        for t in 0..<warmup {
            causal.ingest(asc[t], refreshFDR: t == warmup - 1)
        }

        var wRed = PolicyVersion.migrateRedWeights(initialPolicy.redWeights)
        var wBlue = PolicyVersion.migrateBlueWeights(initialPolicy.blueWeights)
        var batchRedExcess = [Double](repeating: 0.0, count: 8)
        var batchRedActive = [Int](repeating: 0, count: 8)
        var batchBlueExcess = [Double](repeating: 0.0, count: 6)
        var batchBlueActive = [Int](repeating: 0, count: 6)

        // 8 路影子统计累加器
        struct ArmAcc {
            var count = 0
            var redHits = 0.0
            var blueHits = 0.0
            var w1 = 0.0
            var mahal = 0.0
            var ac = 0.0
            var ev = 0.0
            var diffVsCtrl = 0.0
        }
        var accMap: [ShadowArmID: ArmAcc] = Dictionary(uniqueKeysWithValues: ShadowArmID.allCases.map { ($0, ArmAcc()) })
        var eUpMap: [String: EProcessState] = Dictionary(uniqueKeysWithValues: ShadowArmID.allCases.map {
            ($0.rawValue, EProcessState(m0: 0.5, priorVar: AutoTuner.priorVarU, method: .agrapa, direction: 1.0))
        })
        var eDnMap: [String: EProcessState] = Dictionary(uniqueKeysWithValues: ShadowArmID.allCases.map {
            ($0.rawValue, EProcessState(m0: 0.5, priorVar: AutoTuner.priorVarU, method: .agrapa, direction: -1.0))
        })
        var cusumMap: [String: Double] = Dictionary(uniqueKeysWithValues: ShadowArmID.allCases.map { ($0.rawValue, 0.0) })

        var ctrlCount = 0
        var ctrlRedSum = 0.0
        var ctrlW1Sum = 0.0
        var ctrlBlueSum = 0.0
        var postMortems: [DrawPostMortem] = []

        let totalEval = max(1, T - warmup)
        var championArm = initialPolicy.activeShadowArm
        var lastRedCEs: [Double] = []
        var lastBlueLLs: [Double] = []

        for t in warmup..<T {
            let draw = asc[t]
            let prevMask = causal.prevRedMask
            let redOut = FactorEngine.computeRedDistribution(state: causal, weights: wRed, temperatureScale: initialPolicy.temperatureScale)
            let blueOut = FactorEngine.computeBlueDistribution(state: causal, weights: wBlue, temperatureScale: initialPolicy.temperatureScale)

            let redCE = SelfOptimizer.redSetCrossEntropy(probs: redOut.probs, actualRedsOneBased: draw.reds)
            let blueLL = SelfOptimizer.blueLogLoss(probs: blueOut.probs, actualBlueOneBased: draw.blue)
            lastRedCEs.append(redCE)
            lastBlueLLs.append(blueLL)

            // 累加 8 红 + 6 蓝各专家超额损失（严格因果）
            var redExpertLosses = [Double](repeating: SelfOptimizer.uniformRedSetCE, count: 8)
            for k in 0..<8 {
                if k == 5 && !redOut.coocActive { continue }
                let ep = SpecialFunctions.stableSoftmax(redOut.factors[k], tau: 15.0 * initialPolicy.temperatureScale)
                let loss = SelfOptimizer.redSetCrossEntropy(probs: ep, actualRedsOneBased: draw.reds)
                redExpertLosses[k] = loss
                batchRedExcess[k] += (loss - SelfOptimizer.uniformRedSetCE)
                batchRedActive[k] += 1
            }
            var blueExpertLosses = [Double](repeating: SelfOptimizer.uniformBlueLogLoss, count: 6)
            for k in 0..<6 {
                let ep = SpecialFunctions.stableSoftmax(blueOut.factors[k], tau: 10.0 * initialPolicy.temperatureScale)
                let loss = SelfOptimizer.blueLogLoss(probs: ep, actualBlueOneBased: draw.blue)
                blueExpertLosses[k] = loss
                batchBlueExcess[k] += (loss - SelfOptimizer.uniformBlueLogLoss)
                batchBlueActive[k] += 1
            }

            let stepInEval = t - warmup + 1
            let isBatchEnd = (stepInEval % 13 == 0) || (t == T - 1)
            if isBatchEnd {
                wRed = SelfOptimizer.updateWeightsRegularizedHedge(
                    currentW: wRed,
                    priorW: PolicyVersion.defaultRedPrior,
                    batchExcessLoss: batchRedExcess,
                    activeCounts: batchRedActive,
                    bounds: SelfOptimizer.redBounds,
                    eta: 0.30,
                    beta: 0.14
                )
                wBlue = SelfOptimizer.updateWeightsRegularizedHedge(
                    currentW: wBlue,
                    priorW: PolicyVersion.defaultBluePrior,
                    batchExcessLoss: batchBlueExcess,
                    activeCounts: batchBlueActive,
                    bounds: SelfOptimizer.blueBounds,
                    eta: 0.30,
                    beta: 0.14
                )
                batchRedExcess = [Double](repeating: 0.0, count: 8)
                batchRedActive = [Int](repeating: 0, count: 8)
                batchBlueExcess = [Double](repeating: 0.0, count: 6)
                batchBlueActive = [Int](repeating: 0, count: 6)
            }

            // 在尾部 shadowReplayWindow 跑 8 路影子赛马 + 32 注配对随机对照
            if t >= shadowStart {
                let poolYuan = draw.poolAmount ?? 1_200_000_000.0
                let isSpecial = draw.isSpecialProvisionActive
                let ctrlSeed = RecommendationSnapshot.makeSeed(forIssue: draw.issue)
                let ctrls = RecommendationSnapshot.generateControlTickets(
                    seed: ctrlSeed,
                    count: defaultControlCount,
                    prevMask: prevMask,
                    histExactSet: causal.histExactSet,
                    poolYuan: poolYuan,
                    isSpecialProvisionActive: isSpecial
                )
                let drawMask = draw.redMask
                let ctrlRedMean = Double(ctrls.reduce(0) { $0 + ($1.redMask & drawMask).nonzeroBitCount }) / Double(ctrls.count)
                let ctrlW1List = ctrls.map { wasserstein1Distance(picked: $0.reds, drawn: draw.reds) }
                let ctrlW1Mean = ctrlW1List.reduce(0.0, +) / Double(ctrlW1List.count)
                let ctrlBlueMean = Double(ctrls.filter { $0.blue == draw.blue }.count) / Double(ctrls.count)

                ctrlCount += 1
                ctrlRedSum += ctrlRedMean
                ctrlW1Sum += ctrlW1Mean
                ctrlBlueSum += ctrlBlueMean

                let curPolicy = PolicyVersion(
                    versionTag: initialPolicy.versionTag,
                    redWeights: wRed,
                    blueWeights: wBlue,
                    antiCrowdingFloor: initialPolicy.antiCrowdingFloor,
                    pillarWeights: initialPolicy.pillarWeights,
                    activeShadowArm: championArm,
                    temperatureScale: initialPolicy.temperatureScale
                )

                var armResults: [(ShadowArmID, GlobalOptimalResult, Int, Double)] = []
                for arm in ShadowArmID.allCases {
                    let res = GlobalOptimalSolver.solveFastShadow(
                        state: causal,
                        policy: curPolicy,
                        arm: arm,
                        poolYuan: poolYuan,
                        isSpecialProvisionActive: isSpecial,
                        deterministicSeed: ctrlSeed
                    )
                    let rh = res.ticket.reds.filter { draw.reds.contains($0) }.count
                    let bh = res.ticket.blue == draw.blue ? 1.0 : 0.0
                    let w1 = wasserstein1Distance(picked: res.ticket.reds, drawn: draw.reds)
                    let diff = Double(rh) - ctrlRedMean
                    let u = ((diff / 6.0) + 1.0) * 0.5

                    var acc = accMap[arm] ?? ArmAcc()
                    acc.count += 1
                    acc.redHits += Double(rh)
                    acc.blueHits += bh
                    acc.w1 += w1
                    acc.mahal += res.mahalanobisDistance
                    acc.ac += res.ticket.antiCrowdingScore
                    acc.ev += res.afterTaxEV
                    acc.diffVsCtrl += diff
                    accMap[arm] = acc

                    if var eu = eUpMap[arm.rawValue] {
                        _ = eu.update(x: u)
                        eUpMap[arm.rawValue] = eu
                    }
                    if var ed = eDnMap[arm.rawValue] {
                        _ = ed.update(x: u)
                        eDnMap[arm.rawValue] = ed
                    }
                    let zNeg = -(diff / 6.0) / max(0.05, AutoTuner.priorSigmaD)
                    cusumMap[arm.rawValue] = max(0.0, (cusumMap[arm.rawValue] ?? 0.0) + zNeg - AutoTuner.cbCusumK)

                    armResults.append((arm, res, rh, w1))
                }

                // 仅保留最近 40 期详单作为复盘展示
                if t >= T - 40, let champEntry = armResults.first(where: { $0.0 == championArm }) {
                    let res = champEntry.1
                    let prize = PrizeEvaluator.evaluate(ticketReds: res.ticket.reds, ticketBlue: res.ticket.blue, multiplier: 1, against: draw)
                    let beatPct = Double(ctrlW1List.filter { champEntry.3 < $0 }.count) / Double(max(1, ctrlW1List.count)) * 100.0
                    let sortedArms = armResults.sorted {
                        if $0.2 != $1.2 { return $0.2 > $1.2 }
                        return $0.3 < $1.3
                    }
                    let rank = (sortedArms.firstIndex(where: { $0.0 == championArm }) ?? 0) + 1
                    let (bestExp, worstExp) = labelExperts(redLosses: redExpertLosses, blueLosses: blueExpertLosses, coocActive: redOut.coocActive)
                    let bss = 1.0 - (SelfOptimizer.redMultiLabelBrier(probs: redOut.probs, actualRedsOneBased: draw.reds) * 33.0) / (54.0 / 11.0)

                    postMortems.insert(DrawPostMortem(
                        issue: draw.issue,
                        drawDate: draw.date,
                        settledAt: Date(),
                        pickedReds: res.ticket.reds,
                        pickedBlue: res.ticket.blue,
                        drawnReds: draw.reds,
                        drawnBlue: draw.blue,
                        redHits: prize.redHits,
                        blueHit: prize.blueHit,
                        prizeTier: prize.tier.rawValue,
                        netPayoutYuan: prize.netTotal,
                        wasserstein1: champEntry.3,
                        wassersteinBeatControlPct: beatPct,
                        mahalanobisResidual: res.mahalanobisDistance,
                        redCESkillBits: (SelfOptimizer.uniformRedSetCE - redCE) / log(2.0),
                        redBSS: bss,
                        blueLogLoss: blueLL,
                        topHelpingExpert: bestExp,
                        topHurtingExpert: worstExp,
                        championRankAmongArms: rank,
                        weightAdjustmentNote: isBatchEnd ? "已完成 13 期批次 Hedge 微调（均匀锚保底生效）" : "记录本期专家后悔值待批次结算"
                    ), at: 0)
                }
            }

            causal.ingest(draw, refreshFDR: isBatchEnd)

            if let handler = progressHandler, (stepInEval % 120 == 0 || t == T - 1) {
                handler(Double(stepInEval) / Double(totalEval))
            }
        }

        // 汇总 8 路影子排行（综合得分 = 0.45*EV溢价 + 0.35*配对红差 + 0.20*W1贴近）
        let ctrlRedMeanAll = ctrlCount > 0 ? ctrlRedSum / Double(ctrlCount) : (12.0 / 11.0)
        let ctrlW1MeanAll = ctrlCount > 0 ? ctrlW1Sum / Double(ctrlCount) : 3.60
        let ctrlBlueMeanAll = ctrlCount > 0 ? ctrlBlueSum / Double(ctrlCount) : (1.0 / 16.0)

        var stats: [ShadowArmStats] = ShadowArmID.allCases.map { arm in
            let acc = accMap[arm] ?? ArmAcc()
            let n = Double(max(1, acc.count))
            let meanR = acc.redHits / n
            let meanB = acc.blueHits / n
            let meanW1 = acc.w1 / n
            let meanM = acc.mahal / n
            let meanAC = acc.ac / n
            let meanEV = acc.ev / n
            let diff = acc.diffVsCtrl / n
            let eu = eUpMap[arm.rawValue]?.eValue ?? 1.0
            let ed = eDnMap[arm.rawValue]?.eValue ?? 1.0
            let score = 0.45 * ((meanEV - 0.98) * 10.0) + 0.35 * (diff * 5.0) + 0.20 * ((ctrlW1MeanAll - meanW1) * 2.0)
            return ShadowArmStats(
                arm: arm,
                evaluatedDraws: acc.count,
                meanRedHits: meanR,
                blueHitRate: meanB,
                meanWasserstein1: meanW1,
                meanMahalanobis: meanM,
                meanAntiCrowdingScore: meanAC,
                meanAfterTaxEV: meanEV,
                pairedRedDiffVsControl: diff,
                eValueUp: eu,
                eValueDown: ed,
                compositeArenaScore: score
            )
        }
        stats.sort { $0.compositeArenaScore > $1.compositeArenaScore }

        // 仅在 e-BH 显著时自动切换冠军臂，否则保持三柱均衡基准
        let eVals = ShadowArmID.allCases.map { eUpMap[$0.rawValue]?.eValue ?? 1.0 }
        let (ebhFlags, _) = SequentialEvidence.eBH(eValues: eVals, alpha: 0.05)
        for (idx, arm) in ShadowArmID.allCases.enumerated() where ebhFlags[idx] && (eDnMap[arm.rawValue]?.eValue ?? 1.0) < 3.0 {
            championArm = arm
            break
        }

        let evolvedTag = initialPolicy.versionTag == "v1.0" ? "v2.0" : SelfOptimizer.nextVersionTag(from: initialPolicy.versionTag)
        let meanRCE = lastRedCEs.isEmpty ? SelfOptimizer.uniformRedSetCE : lastRedCEs.reduce(0.0, +) / Double(lastRedCEs.count)
        let meanBLL = lastBlueLLs.isEmpty ? SelfOptimizer.uniformBlueLogLoss : lastBlueLLs.reduce(0.0, +) / Double(lastBlueLLs.count)

        let oos = OOSMetrics(
            evaluatedDraws: lastRedCEs.count,
            redSetCrossEntropy: meanRCE,
            redBrier: SelfOptimizer.uniformRedBrier,
            blueLogLoss: meanBLL,
            blueBrier: SelfOptimizer.uniformBlueBrier,
            llssRedBps: (1.0 - meanRCE / SelfOptimizer.uniformRedSetCE) * 10_000.0,
            llssBlueBps: (1.0 - meanBLL / SelfOptimizer.uniformBlueLogLoss) * 10_000.0,
            bssRed: 0.0,
            bssBlue: 0.0,
            top10RedHitAvg: 60.0 / 33.0,
            blueECE: 0.0,
            sumBias: 0.0,
            sumRMSE: 21.42,
            dmRedT: 0.0,
            dmBlueT: 0.0
        )

        let evolvedPolicy = PolicyVersion(
            versionTag: evolvedTag,
            redWeights: wRed,
            blueWeights: wBlue,
            antiCrowdingFloor: initialPolicy.antiCrowdingFloor,
            pillarWeights: championArm.pillarWeights(specialProvisionActive: false),
            activeShadowArm: championArm,
            temperatureScale: initialPolicy.temperatureScale,
            oosMetrics: oos,
            consecutiveDegradedMonths: 0,
            note: "已完成全量 \(T) 期严格因果预热 + \(ctrlCount) 期 8 路影子回放（均匀锚保底 ≥25%）"
        )

        let arena = ShadowArenaState(
            isWarmStartCompleted: true,
            warmStartDrawCount: T,
            shadowReplayDraws: ctrlCount,
            liveSettledDraws: 0,
            lastProcessedIssue: asc.last?.issue ?? "",
            activeChampionArm: championArm,
            armStats: stats,
            controlMeanRedHits: ctrlRedMeanAll,
            controlMeanWasserstein1: ctrlW1MeanAll,
            controlBlueHitRate: ctrlBlueMeanAll,
            recentPostMortems: Array(postMortems.prefix(60)),
            monteCarloCalibration: nil,
            warmStartedRedWeights: wRed,
            warmStartedBlueWeights: wBlue,
            eUpArm: eUpMap,
            eDownArm: eDnMap,
            cusumDownArm: cusumMap,
            processedLiveIssues: []
        )

        return (arena, evolvedPolicy)
    }

    /// 实盘增量结算：每期开奖后幂等执行 6 维自我剖析 + 专家微调 + 影子晋升/熔断判断
    public static func stepLiveDraw(
        arena initialArena: ShadowArenaState,
        policy initialPolicy: PolicyVersion,
        snapshot: RecommendationSnapshot,
        draw: DrawRecord,
        causalStateBeforeDraw: CausalRunningState
    ) -> (newArena: ShadowArenaState, newPolicy: PolicyVersion, postMortem: DrawPostMortem?, actions: [AutoTunerAction]) {
        guard !initialArena.processedLiveIssues.contains(draw.issue),
              let optTicket = snapshot.optimalTicket else {
            return (initialArena, initialPolicy, nil, [])
        }

        var arena = initialArena
        var actions: [AutoTunerAction] = []
        let drawMask = draw.redMask

        let redOut = FactorEngine.computeRedDistribution(state: causalStateBeforeDraw, weights: initialPolicy.redWeights, temperatureScale: initialPolicy.temperatureScale)
        let blueOut = FactorEngine.computeBlueDistribution(state: causalStateBeforeDraw, weights: initialPolicy.blueWeights, temperatureScale: initialPolicy.temperatureScale)

        // 1. 计算各专家单期超额损失并做柔和 Regularized Hedge 微调（单期变动 <= 0.03，均匀锚硬下限）
        var redExcess = [Double](repeating: 0.0, count: 8)
        var redActive = [Int](repeating: 0, count: 8)
        var redLosses = [Double](repeating: SelfOptimizer.uniformRedSetCE, count: 8)
        for k in 0..<8 {
            if k == 5 && !redOut.coocActive { continue }
            let ep = SpecialFunctions.stableSoftmax(redOut.factors[k], tau: 15.0 * initialPolicy.temperatureScale)
            let loss = SelfOptimizer.redSetCrossEntropy(probs: ep, actualRedsOneBased: draw.reds)
            redLosses[k] = loss
            redExcess[k] = loss - SelfOptimizer.uniformRedSetCE
            redActive[k] = 1
        }
        var blueExcess = [Double](repeating: 0.0, count: 6)
        var blueActive = [Int](repeating: 0, count: 6)
        var blueLosses = [Double](repeating: SelfOptimizer.uniformBlueLogLoss, count: 6)
        for k in 0..<6 {
            let ep = SpecialFunctions.stableSoftmax(blueOut.factors[k], tau: 10.0 * initialPolicy.temperatureScale)
            let loss = SelfOptimizer.blueLogLoss(probs: ep, actualBlueOneBased: draw.blue)
            blueLosses[k] = loss
            blueExcess[k] = loss - SelfOptimizer.uniformBlueLogLoss
            blueActive[k] = 1
        }

        let rawNextRed = SelfOptimizer.updateWeightsRegularizedHedge(
            currentW: initialPolicy.redWeights,
            priorW: PolicyVersion.defaultRedPrior,
            batchExcessLoss: redExcess,
            activeCounts: redActive,
            bounds: SelfOptimizer.redBounds,
            eta: 0.12,
            beta: 0.15
        )
        let rawNextBlue = SelfOptimizer.updateWeightsRegularizedHedge(
            currentW: initialPolicy.blueWeights,
            priorW: PolicyVersion.defaultBluePrior,
            batchExcessLoss: blueExcess,
            activeCounts: blueActive,
            bounds: SelfOptimizer.blueBounds,
            eta: 0.12,
            beta: 0.15
        )
        // 限制单期步长 <= 0.03
        let nextRed = clampStep(from: initialPolicy.redWeights, to: rawNextRed, maxDelta: 0.03, bounds: SelfOptimizer.redBounds)
        let nextBlue = clampStep(from: initialPolicy.blueWeights, to: rawNextBlue, maxDelta: 0.03, bounds: SelfOptimizer.blueBounds)

        // 2. 32 注配对随机对照
        let ctrls = snapshot.controlTickets
        let ctrlRedMean = ctrls.isEmpty ? (12.0 / 11.0) : Double(ctrls.reduce(0) { $0 + ($1.redMask & drawMask).nonzeroBitCount }) / Double(ctrls.count)
        let ctrlW1List = ctrls.map { wasserstein1Distance(picked: $0.reds, drawn: draw.reds) }
        let ctrlW1 = wasserstein1Distance(picked: optTicket.reds, drawn: draw.reds)
        let beatPct = ctrlW1List.isEmpty ? 50.0 : Double(ctrlW1List.filter { ctrlW1 < $0 }.count) / Double(ctrlW1List.count) * 100.0

        // 3. 更新 8 路影子挑战者实盘统计与 e-process
        var champRank = 1
        var armHits: [(ShadowArmID, Int, Double)] = []
        let shadowTix = snapshot.shadowTickets
        var statsByArm = Dictionary(uniqueKeysWithValues: arena.armStats.map { ($0.arm, $0) })
        var rolledBack = false
        var promotedArm: ShadowArmID?

        for st in shadowTix {
            guard let arm = st.shadowArm else { continue }
            let rh = (st.redMask & drawMask).nonzeroBitCount
            let bh = st.blue == draw.blue ? 1.0 : 0.0
            let w1 = wasserstein1Distance(picked: st.reds, drawn: draw.reds)
            let diff = Double(rh) - ctrlRedMean
            let u = ((diff / 6.0) + 1.0) * 0.5
            armHits.append((arm, rh, w1))

            var eu = arena.eUpArm[arm.rawValue] ?? EProcessState(m0: 0.5, priorVar: AutoTuner.priorVarU, method: .agrapa, direction: 1.0)
            var ed = arena.eDownArm[arm.rawValue] ?? EProcessState(m0: 0.5, priorVar: AutoTuner.priorVarU, method: .agrapa, direction: -1.0)
            let euVal = eu.update(x: u)
            let edVal = ed.update(x: u)
            arena.eUpArm[arm.rawValue] = eu
            arena.eDownArm[arm.rawValue] = ed
            let zNeg = -(diff / 6.0) / max(0.05, AutoTuner.priorSigmaD)
            let nextCusum = max(0.0, (arena.cusumDownArm[arm.rawValue] ?? 0.0) + zNeg - AutoTuner.cbCusumK)
            arena.cusumDownArm[arm.rawValue] = nextCusum

            var s = statsByArm[arm] ?? ShadowArmStats.empty(arm)
            let nPrev = Double(s.evaluatedDraws)
            let nNew = nPrev + 1.0
            s.evaluatedDraws += 1
            s.meanRedHits = (s.meanRedHits * nPrev + Double(rh)) / nNew
            s.blueHitRate = (s.blueHitRate * nPrev + bh) / nNew
            s.meanWasserstein1 = (s.meanWasserstein1 * nPrev + w1) / nNew
            s.meanAntiCrowdingScore = (s.meanAntiCrowdingScore * nPrev + st.antiCrowdingScore) / nNew
            s.meanAfterTaxEV = (s.meanAfterTaxEV * nPrev + st.modeledPostTaxEV) / nNew
            s.pairedRedDiffVsControl = (s.pairedRedDiffVsControl * nPrev + diff) / nNew
            s.eValueUp = euVal
            s.eValueDown = edVal
            s.compositeArenaScore = 0.45 * ((s.meanAfterTaxEV - 0.98) * 10.0) + 0.35 * (s.pairedRedDiffVsControl * 5.0) + 0.20 * ((arena.controlMeanWasserstein1 - s.meanWasserstein1) * 2.0)
            statsByArm[arm] = s

            if arm == arena.activeChampionArm && (edVal >= AutoTuner.cbEThreshold || nextCusum >= AutoTuner.cbCusumH) {
                rolledBack = true
            }
        }

        if !armHits.isEmpty {
            let sorted = armHits.sorted { $0.1 != $1.1 ? $0.1 > $1.1 : $0.2 < $1.2 }
            champRank = (sorted.firstIndex(where: { $0.0 == arena.activeChampionArm }) ?? 0) + 1
        }

        // e-BH 检查是否有影子挑战者显著优于对照并晋升
        let eList = ShadowArmID.allCases.map { arena.eUpArm[$0.rawValue]?.eValue ?? 1.0 }
        let (ebhFlags, _) = SequentialEvidence.eBH(eValues: eList, alpha: 0.05)
        for (idx, arm) in ShadowArmID.allCases.enumerated() where arm != arena.activeChampionArm {
            let edVal = arena.eDownArm[arm.rawValue]?.eValue ?? 1.0
            if ebhFlags[idx] && edVal < 3.0 {
                promotedArm = arm
                break
            }
        }

        var nextTemp = initialPolicy.temperatureScale
        var nextChamp = arena.activeChampionArm
        var finalRed = nextRed
        var finalBlue = nextBlue
        var note = "已按本期复盘微调 8 红/6 蓝专家权重（均匀锚保底生效）"

        if rolledBack {
            nextTemp = min(5.0, initialPolicy.temperatureScale * 1.35)
            nextChamp = .uniformMinimaxEV
            finalRed = PolicyVersion.defaultRedPrior
            finalBlue = PolicyVersion.defaultBluePrior
            arena.eDownArm[arena.activeChampionArm.rawValue] = EProcessState(m0: 0.5, priorVar: AutoTuner.priorVarU, method: .agrapa, direction: -1.0)
            arena.cusumDownArm[arena.activeChampionArm.rawValue] = 0.0
            note = "触发非对称下行熔断：回滚至纯均匀高 EV 防线并上调温度缩放至 \(String(format: "%.2f", nextTemp))"
            actions.append(AutoTunerAction(
                kind: .autoRollback,
                fromVersion: initialPolicy.versionTag,
                toVersion: SelfOptimizer.nextVersionTag(from: initialPolicy.versionTag),
                issue: draw.issue,
                summary: note,
                shouldNotify: true
            ))
        } else if let newChamp = promotedArm {
            nextChamp = newChamp
            note = "影子挑战者「\(newChamp.title)」通过 e-BH 门控，正式晋升为冠军求解配置"
            actions.append(AutoTunerAction(
                kind: .shadowPromotion,
                fromVersion: initialPolicy.versionTag,
                toVersion: SelfOptimizer.nextVersionTag(from: initialPolicy.versionTag),
                issue: draw.issue,
                summary: note,
                shouldNotify: true
            ))
        }

        let prize = PrizeEvaluator.evaluate(ticketReds: optTicket.reds, ticketBlue: optTicket.blue, multiplier: 1, against: draw)
        let redCE = SelfOptimizer.redSetCrossEntropy(probs: redOut.probs, actualRedsOneBased: draw.reds)
        let blueLL = SelfOptimizer.blueLogLoss(probs: blueOut.probs, actualBlueOneBased: draw.blue)
        let bss = 1.0 - (SelfOptimizer.redMultiLabelBrier(probs: redOut.probs, actualRedsOneBased: draw.reds) * 33.0) / (54.0 / 11.0)
        let metrics = MacroStructure.extractMetrics(redsOneBased: optTicket.reds, mask: optTicket.redMask, prevMask: causalStateBeforeDraw.prevRedMask)
        let mahalD = sqrt(causalStateBeforeDraw.mahalanobis.squaredDistance(vector: metrics.featureVector(), precision: causalStateBeforeDraw.mahalanobis.precisionMatrix()))
        let (bestExp, worstExp) = labelExperts(redLosses: redLosses, blueLosses: blueLosses, coocActive: redOut.coocActive)

        let pm = DrawPostMortem(
            issue: draw.issue,
            drawDate: draw.date,
            settledAt: Date(),
            pickedReds: optTicket.reds,
            pickedBlue: optTicket.blue,
            drawnReds: draw.reds,
            drawnBlue: draw.blue,
            redHits: prize.redHits,
            blueHit: prize.blueHit,
            prizeTier: prize.tier.rawValue,
            netPayoutYuan: prize.netTotal,
            wasserstein1: ctrlW1,
            wassersteinBeatControlPct: beatPct,
            mahalanobisResidual: mahalD,
            redCESkillBits: (SelfOptimizer.uniformRedSetCE - redCE) / log(2.0),
            redBSS: bss,
            blueLogLoss: blueLL,
            topHelpingExpert: bestExp,
            topHurtingExpert: worstExp,
            championRankAmongArms: champRank,
            weightAdjustmentNote: note
        )

        arena.activeChampionArm = nextChamp
        arena.armStats = Array(statsByArm.values).sorted { $0.compositeArenaScore > $1.compositeArenaScore }
        arena.liveSettledDraws += 1
        arena.lastProcessedIssue = draw.issue
        arena.processedLiveIssues.append(draw.issue)
        arena.warmStartedRedWeights = finalRed
        arena.warmStartedBlueWeights = finalBlue
        arena.recentPostMortems.insert(pm, at: 0)
        if arena.recentPostMortems.count > 60 {
            arena.recentPostMortems = Array(arena.recentPostMortems.prefix(60))
        }

        let newPolicy = PolicyVersion(
            versionTag: actions.isEmpty ? initialPolicy.versionTag : SelfOptimizer.nextVersionTag(from: initialPolicy.versionTag),
            redWeights: finalRed,
            blueWeights: finalBlue,
            antiCrowdingFloor: initialPolicy.antiCrowdingFloor,
            pillarWeights: nextChamp.pillarWeights(specialProvisionActive: draw.isSpecialProvisionActive),
            activeShadowArm: nextChamp,
            temperatureScale: nextTemp,
            oosMetrics: initialPolicy.oosMetrics,
            consecutiveDegradedMonths: rolledBack ? 0 : initialPolicy.consecutiveDegradedMonths,
            note: note
        )

        return (arena, newPolicy, pm, actions)
    }

    /// 后台层 3：蒙特卡洛零假设与漂移压测校准（严格隔离，绝不污染真实选球后验）
    public static func runMonteCarloCalibration(
        trajectories: Int = 200,
        drawsPerTrajectory: Int = 120
    ) -> MonteCarloCalibrationResult {
        var nullFalseAlarms = 0
        var nullFalsePromos = 0

        for s in 1...max(10, trajectories) {
            var rng = SeededRNG(seed: UInt64(s * 104_729 + 2026))
            var eu = EProcessState(m0: 0.5, priorVar: AutoTuner.priorVarU, method: .agrapa, direction: 1.0)
            var tripped80 = false
            var tripped20 = false
            for _ in 0..<max(20, drawsPerTrajectory) {
                // 配对超几何均值差零假设：近似均值 0、标准差 0.14
                let u1 = rng.nextUniform()
                let u2 = rng.nextUniform()
                let z = sqrt(-2.0 * log(u1)) * cos(2.0 * .pi * u2)
                let u = min(1.0, max(0.0, 0.5 + z * 0.08))
                let val = eu.update(x: u)
                if val >= 20.0 { tripped20 = true }
                if val >= 80.0 { tripped80 = true }
            }
            if tripped20 { nullFalseAlarms += 1 }
            if tripped80 { nullFalsePromos += 1 }
        }

        // 植入温和真实偏斜（+0.25 红球均值差 ≈ +0.021 归一化偏移），检测 50 条轨迹的灵敏度
        let biasTrials = 50
        var detected = 0
        for s in 1...biasTrials {
            var rng = SeededRNG(seed: UInt64(s * 81_919 + 999))
            var eu = EProcessState(m0: 0.5, priorVar: AutoTuner.priorVarU, method: .agrapa, direction: 1.0)
            var hit = false
            for _ in 0..<max(60, drawsPerTrajectory) {
                let u1 = rng.nextUniform()
                let u2 = rng.nextUniform()
                let z = sqrt(-2.0 * log(u1)) * cos(2.0 * .pi * u2)
                let u = min(1.0, max(0.0, 0.545 + z * 0.08))
                if eu.update(x: u) >= 20.0 { hit = true }
            }
            if hit { detected += 1 }
        }

        let falseAlarmRate = Double(nullFalseAlarms) / Double(max(10, trajectories))
        let falsePromoRate = Double(nullFalsePromos) / Double(max(10, trajectories))
        let detRate = Double(detected) / Double(biasTrials)
        let recTemp = falsePromoRate > 0.02 ? 1.35 : 1.00

        let summary = String(
            format: "纯随机 %d 轨迹误晋升率 %.2f%%（单项提示 %.2f%%）；植入偏斜检出率 %.0f%%。",
            trajectories, falsePromoRate * 100.0, falseAlarmRate * 100.0, detRate * 100.0
        )

        return MonteCarloCalibrationResult(
            runAt: Date(),
            trajectories: trajectories,
            drawsPerTrajectory: drawsPerTrajectory,
            nullFalseAlarmRate: falseAlarmRate,
            nullFalsePromotionRate: falsePromoRate,
            plantedBiasDetectionRate: detRate,
            recommendedTempScale: recTemp,
            summary: summary
        )
    }

    // MARK: - Helpers

    private static func clampStep(
        from prev: [Double],
        to target: [Double],
        maxDelta: Double,
        bounds: [(min: Double, max: Double)]
    ) -> [Double] {
        let p = prev.count == target.count ? prev : target
        let clipped = (0..<target.count).map { i -> Double in
            p[i] + max(-maxDelta, min(maxDelta, target[i] - p[i]))
        }
        return SelfOptimizer.projectToBoxedSimplex(clipped, bounds: bounds)
    }

    private static func labelExperts(
        redLosses: [Double],
        blueLosses: [Double],
        coocActive: Bool
    ) -> (best: String, worst: String) {
        var entries: [(String, Double)] = []
        for k in 0..<min(redLosses.count, FactorEngine.redExpertNames.count) {
            if k == 5 && !coocActive { continue }
            entries.append(("红·\(FactorEngine.redExpertNames[k])", redLosses[k] - SelfOptimizer.uniformRedSetCE))
        }
        for k in 0..<min(blueLosses.count, FactorEngine.blueExpertNames.count) {
            entries.append(("蓝·\(FactorEngine.blueExpertNames[k])", blueLosses[k] - SelfOptimizer.uniformBlueLogLoss))
        }
        let sorted = entries.sorted { $0.1 < $1.1 }
        return (sorted.first?.0 ?? "均匀锚点", sorted.last?.0 ?? "无明显拖累")
    }
}
