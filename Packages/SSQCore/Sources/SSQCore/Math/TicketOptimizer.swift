import Foundation

/// 模块三（选号搜索层）：Efraimidis-Spirakis 无放回采样 + 多起点局部交换模拟退火 + 汉明多样性筛选
public enum TicketOptimizer {
    public static func generateTickets(
        state: CausalRunningState,
        policy: PolicyVersion,
        style: RecommendationStyle,
        isSpecialProvisionActive: Bool,
        topK: Int = 5,
        seed: UInt64? = nil,
        temperatureScale: Double = 1.0
    ) -> [RecommendedTicket] {
        if style == .unifiedOptimal {
            let res = GlobalOptimalSolver.solveExact(
                state: state,
                policy: policy,
                isSpecialProvisionActive: isSpecialProvisionActive,
                temperatureScale: temperatureScale
            )
            return [res.ticket]
        }
        var rng = SeededRNG(seed: seed ?? UInt64.random(in: 1...UInt64.max))
        let lut = MacroLUT.shared

        let pRed: [Double]
        let pBlue: [Double]
        if style == .classicCold {
            let cold = FactorEngine.computeClassicColdDistributions(
                state: state,
                temperatureScale: temperatureScale
            )
            pRed = cold.red
            pBlue = cold.blue
        } else {
            pRed = FactorEngine.computeRedDistribution(
                state: state,
                weights: policy.redWeights,
                temperatureScale: temperatureScale
            ).probs
            pBlue = FactorEngine.computeBlueDistribution(
                state: state,
                weights: policy.blueWeights,
                temperatureScale: temperatureScale
            ).probs
        }

        let styleWeights = style.weights(specialProvisionActive: isSpecialProvisionActive)
        let prevMask = state.prevRedMask
        let histSet = state.histExactSet

        // 1. O(16) 联合选蓝（或针对反大众高 EV 强化蓝球文化冷门权重）
        let bestBlue = pickBestBlue(
            pBlue: pBlue,
            style: style,
            weights: styleWeights
        )
        let blueLogProb = log(max(1e-12, pBlue[Int(bestBlue - 1)]))

        // 2. 阶段 1: ES 加权无放回采样 256 种子（gamma = 2.0）
        let esWeights = pRed.map { $0 * $0 }
        var pool: [UInt64: CachedEval] = [:]
        pool.reserveCapacity(4096)

        var seeds: [(mask: UInt64, score: Double)] = []
        seeds.reserveCapacity(256)

        for _ in 0..<256 {
            let mask = sampleESWithoutReplacement(weights: esWeights, k: 6, rng: &rng)
            let eval = evaluate(
                mask: mask,
                blue: bestBlue,
                blueLogProb: blueLogProb,
                pRed: pRed,
                style: style,
                weights: styleWeights,
                prevMask: prevMask,
                histExactSet: histSet,
                lut: lut
            )
            pool[mask] = eval
            seeds.append((mask, eval.objective))
        }

        // 选取评分最高且互不重复的 8 个起点
        let sortedSeeds = seeds.sorted { $0.score > $1.score }
        var starts: [(mask: UInt64, score: Double)] = []
        var seenStart = Set<UInt64>()
        for item in sortedSeeds {
            if seenStart.insert(item.mask).inserted {
                starts.append(item)
                if starts.count == 8 { break }
            }
        }

        // 3. 阶段 2: 8 起点 × 400 步 1-swap / 2-swap 指数模拟退火
        let t0 = 0.50
        let t1 = 0.005
        let steps = 400
        for start in starts {
            var curMask = start.mask
            var curScore = start.score
            for step in 0..<steps {
                let temp = t0 * pow(t1 / t0, Double(step) / Double(steps))
                let nSwaps = rng.nextUniform() < 0.80 ? 1 : 2
                let candMask = proposeWeightedSwap(curMask: curMask, nSwaps: nSwaps, pRed: pRed, rng: &rng)
                let candEval: CachedEval
                if let existing = pool[candMask] {
                    candEval = existing
                } else {
                    candEval = evaluate(
                        mask: candMask,
                        blue: bestBlue,
                        blueLogProb: blueLogProb,
                        pRed: pRed,
                        style: style,
                        weights: styleWeights,
                        prevMask: prevMask,
                        histExactSet: histSet,
                        lut: lut
                    )
                    pool[candMask] = candEval
                }
                let delta = candEval.objective - curScore
                if delta >= 0.0 || rng.nextUniform() < exp(delta / temp) {
                    curMask = candMask
                    curScore = candEval.objective
                }
            }
        }

        // 4. 阶段 3: 汉明多样性束筛选（两注红球最大重叠 <= 3，至少 3 球互异）
        let ranked = pool.sorted { $0.value.objective > $1.value.objective }
        var selected: [RecommendedTicket] = []
        var selectedMasks: [UInt64] = []

        for (mask, eval) in ranked {
            let tooClose = selectedMasks.contains { ($0 & mask).nonzeroBitCount > 3 }
            if tooClose { continue }
            selectedMasks.append(mask)
            selected.append(
                RecommendedTicket(
                    reds: eval.reds,
                    blue: bestBlue,
                    style: style,
                    totalObjectiveScore: eval.objective,
                    factorLogProb: eval.factorLogProb,
                    structureScore: eval.structureScore,
                    antiCrowdingScore: eval.antiCrowdingScore,
                    macroMetrics: eval.metrics,
                    summaryReason: buildReason(style: style, eval: eval, blue: bestBlue)
                )
            )
            if selected.count == topK { break }
        }
        return selected
    }

    public static func generateAllStyles(
        state: CausalRunningState,
        policy: PolicyVersion,
        isSpecialProvisionActive: Bool,
        topK: Int = 5,
        temperatureScale: Double = 1.0
    ) -> [RecommendationStyle: [RecommendedTicket]] {
        var result: [RecommendationStyle: [RecommendedTicket]] = [:]
        for style in RecommendationStyle.legacyStyles {
            result[style] = generateTickets(
                state: state,
                policy: policy,
                style: style,
                isSpecialProvisionActive: isSpecialProvisionActive,
                topK: topK,
                temperatureScale: temperatureScale
            )
        }
        return result
    }

    private struct CachedEval {
        let reds: [UInt8]
        let metrics: MacroMetrics
        let factorLogProb: Double
        let structureScore: Double
        let antiCrowdingScore: Double
        let objective: Double
    }

    private static func pickBestBlue(
        pBlue: [Double],
        style: RecommendationStyle,
        weights: StyleWeights
    ) -> UInt8 {
        var bestBlue: UInt8 = 1
        var bestScore = -Double.infinity
        let dummyReds: [UInt8] = [4, 14, 20, 25, 32, 33]
        let dummyMask: UInt64 = DrawRecord(issue: "b", date: "", reds: dummyReds, blue: 1).redMask
        for b in 1...16 {
            let lp = log(max(1e-12, pBlue[b - 1]))
            let ev = AntiCrowdingEV.score(
                redsOneBased: dummyReds,
                redMask: dummyMask,
                blueOneBased: UInt8(b),
                prevMask: 0,
                histExactSet: []
            )
            let sc = weights.thetaFac * lp + weights.thetaEV * (ev / 100.0)
            if style == .antiCrowdingEV && b <= 12 {
                // 鼓励反日历区间蓝球 13-16（配合文化惩罚自然脱颖而出）
                let adj = sc - 0.15
                if adj > bestScore {
                    bestScore = adj
                    bestBlue = UInt8(b)
                }
            } else if sc > bestScore {
                bestScore = sc
                bestBlue = UInt8(b)
            }
        }
        return bestBlue
    }

    private static func evaluate(
        mask: UInt64,
        blue: UInt8,
        blueLogProb: Double,
        pRed: [Double],
        style: RecommendationStyle,
        weights: StyleWeights,
        prevMask: UInt64,
        histExactSet: Set<UInt64>,
        lut: MacroLUT
    ) -> CachedEval {
        let reds = decodeRedsOneBased(mask: mask)
        let metrics = MacroStructure.extractMetrics(redsOneBased: reds, mask: mask, prevMask: prevMask)
        let strScore = MacroStructure.structureScore(metrics: metrics, lut: lut)
        let evScore = AntiCrowdingEV.score(
            redsOneBased: reds,
            redMask: mask,
            blueOneBased: blue,
            prevMask: prevMask,
            histExactSet: histExactSet
        )

        var redLogSum = 0.0
        for r in reds {
            redLogSum += log(max(1e-12, pRed[Int(r - 1)]))
        }
        let facLogProb = redLogSum + blueLogProb

        var penalty = 0.0
        if style == .balancedShape {
            if !(75...129).contains(metrics.sum) || metrics.ac < 6 || !(2...4).contains(metrics.oddCount) || !(2...4).contains(metrics.bigCount) {
                penalty = -1_000_000.0
            }
        } else if style == .antiCrowdingEV {
            if histExactSet.contains(mask) {
                penalty = -1_000_000.0
            }
        }

        let obj = weights.thetaFac * facLogProb
            + weights.thetaStr * strScore
            + weights.thetaEV * (evScore / 100.0)
            + penalty

        return CachedEval(
            reds: reds,
            metrics: metrics,
            factorLogProb: facLogProb,
            structureScore: strScore,
            antiCrowdingScore: evScore,
            objective: obj
        )
    }

    private static func sampleESWithoutReplacement(
        weights: [Double],
        k: Int,
        rng: inout SeededRNG
    ) -> UInt64 {
        var keys: [(idx: Int, key: Double)] = []
        keys.reserveCapacity(weights.count)
        for i in 0..<weights.count {
            let w = max(1e-12, weights[i])
            let key = log(rng.nextUniform()) / w
            keys.append((i, key))
        }
        keys.sort { $0.key > $1.key }
        var mask: UInt64 = 0
        for idx in 0..<k {
            mask |= (UInt64(1) << UInt64(keys[idx].idx))
        }
        return mask
    }

    private static func proposeWeightedSwap(
        curMask: UInt64,
        nSwaps: Int,
        pRed: [Double],
        rng: inout SeededRNG
    ) -> UInt64 {
        var mask = curMask
        for _ in 0..<nSwaps {
            var inIndices: [Int] = []
            var outIndices: [Int] = []
            inIndices.reserveCapacity(6)
            outIndices.reserveCapacity(27)
            for i in 0..<33 {
                if (mask & (UInt64(1) << UInt64(i))) != 0 {
                    inIndices.append(i)
                } else {
                    outIndices.append(i)
                }
            }
            let dropPos = Int(rng.next() % UInt64(inIndices.count))
            let dropIdx = inIndices[dropPos]
            mask &= ~(UInt64(1) << UInt64(dropIdx))

            // 按 pRed 加权抽样一个未入选号码
            let totalW = outIndices.reduce(0.0) { $0 + max(1e-9, pRed[$1]) }
            var target = rng.nextUniform() * totalW
            var chosen = outIndices[outIndices.count - 1]
            for cand in outIndices {
                target -= max(1e-9, pRed[cand])
                if target <= 0.0 {
                    chosen = cand
                    break
                }
            }
            mask |= (UInt64(1) << UInt64(chosen))
        }
        return mask
    }

    @inline(__always)
    public static func decodeRedsOneBased(mask: UInt64) -> [UInt8] {
        var reds: [UInt8] = []
        reds.reserveCapacity(6)
        var m = mask & RandomnessAudit.validRedMask
        while m != 0 {
            let idx = m.trailingZeroBitCount
            reds.append(UInt8(idx + 1))
            m &= (m &- 1)
        }
        return reds
    }

    private static func buildReason(style: RecommendationStyle, eval: CachedEval, blue: UInt8) -> String {
        let m = eval.metrics
        switch style {
        case .unifiedOptimal:
            return "全局唯一最优 · 和值 \(m.sum) · AC \(m.ac) · 反拥挤 \(Int(eval.antiCrowdingScore.rounded())) 分"
        case .compositeOptimal:
            return "和值 \(m.sum) · AC \(m.ac) · 三区 \(m.zoneString) · 反拥挤 \(Int(eval.antiCrowdingScore.rounded())) 分"
        case .classicCold:
            return "冷偏/高遗漏聚焦 · 和值 \(m.sum) · 跨度 \(m.span) · 蓝 \(String(format: "%02d", blue))"
        case .balancedShape:
            return "核心高密形态 · 和值 \(m.sum) · AC \(m.ac) · 奇偶 \(m.oddEvenString) · 大小 \(m.bigSmallString)"
        case .antiCrowdingEV:
            return "非日历/低拥挤高 EV · 差值全散 · 反拥挤 \(Int(eval.antiCrowdingScore.rounded())) 分"
        }
    }
}
