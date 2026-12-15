import Foundation

/// 6 枚红球 10 项宏观结构指标
public struct MacroMetrics: Codable, Sendable, Equatable {
    public let sum: Int
    public let ac: Int
    public let span: Int
    public let oddCount: Int
    public let bigCount: Int
    public let zone1: Int
    public let zone2: Int
    public let zone3: Int
    public let primeLotteryCount: Int
    public let consecGroups: Int
    public let consecPairs: Int
    public let distinctTails: Int
    public let repeatCount: Int

    public var zoneKey: Int { zone1 * 100 + zone2 * 10 + zone3 }
    public var zoneString: String { "\(zone1):\(zone2):\(zone3)" }
    public var oddEvenString: String { "\(oddCount):\(6 - oddCount)" }
    public var bigSmallString: String { "\(bigCount):\(6 - bigCount)" }
}

public struct MetricDiagnosticItem: Codable, Sendable, Equatable, Identifiable {
    public var id: String { name }
    public let name: String
    public let valueDisplay: String
    public let exactProbabilityPct: Double
    public let recommendationRange: String
    public let isInCoreZone: Bool
}

public struct TicketInspectionReport: Codable, Sendable, Equatable {
    public let reds: [UInt8]
    public let blue: UInt8
    public let isHistoricalExactMatch: Bool
    public let matchedIssues: [String]
    public let macroMetrics: MacroMetrics
    public let structureScore: Double
    public let antiCrowdingScore: Double
    public let antiCrowdingBreakdown: AntiCrowdingBreakdown
    public let diagnosticItems: [MetricDiagnosticItem]
    public let adviceList: [String]
}

/// 全部 C(33, 6) = 1,107,568 组合的精确理论查找表（启动一次性位运算枚举，约 20ms，零磁盘占零误差）
public final class MacroLUT: Sendable {
    public static let shared = MacroLUT()

    public let totalCombinations: Int
    public let nlpSum: [Double]       // 0...183
    public let nlpSpan: [Double]      // 0...32
    public let nlpAC: [Double]        // 0...10
    public let nlpOdd: [Double]       // 0...6
    public let nlpBig: [Double]       // 0...6
    public let nlpPrime: [Double]     // 0...6 (中彩网 12 质数口径)
    public let nlpConsec: [Double]    // 0...3
    public let nlpTail: [Double]      // 0...6 (不同尾数个数 2...6)
    public let nlpRepeat: [Double]    // 0...6 (Hypergeom(33,6,6))
    public let nlpZone: [Int: Double] // key = z1*100 + z2*10 + z3

    public let probSum: [Double]
    public let probSpan: [Double]
    public let probAC: [Double]
    public let probOdd: [Double]
    public let probBig: [Double]
    public let probPrime: [Double]
    public let probConsec: [Double]
    public let probTail: [Double]
    public let probRepeat: [Double]
    public let probZone: [Int: Double]

    // 0-indexed 位 0...32 对应红球 01...33
    public static let oddMask: UInt64   = 0x1_5555_5555
    public static let bigMask: UInt64   = 0x1_FFFF_0000
    public static let z1Mask: UInt64    = 0x0_0000_07FF
    public static let z2Mask: UInt64    = 0x0_003F_F800
    public static let primeMask: UInt64 = PrimeConvention.lotteryIncludeOne.bitmask

    private init() {
        var cSum = [Int](repeating: 0, count: 184)
        var cSpan = [Int](repeating: 0, count: 33)
        var cAC = [Int](repeating: 0, count: 11)
        var cOdd = [Int](repeating: 0, count: 7)
        var cBig = [Int](repeating: 0, count: 7)
        var cPrime = [Int](repeating: 0, count: 7)
        var cConsec = [Int](repeating: 0, count: 4)
        var cTail = [Int](repeating: 0, count: 7)
        var cZone = [Int: Int](minimumCapacity: 32)

        var total = 0
        // 精确无误差枚举全部 1,107,568 组 0-indexed (a < b < c < d < e < f in 0...32)
        for a in 0..<28 {
            let va = a + 1
            let mA = UInt64(1) << UInt64(a)
            let tA = UInt32(1) << UInt32(va % 10)
            for b in (a + 1)..<29 {
                let vb = b + 1
                let mAB = mA | (UInt64(1) << UInt64(b))
                let tAB = tA | (UInt32(1) << UInt32(vb % 10))
                let dAB = UInt64(1) << UInt64(vb - va)
                for c in (b + 1)..<30 {
                    let vc = c + 1
                    let mABC = mAB | (UInt64(1) << UInt64(c))
                    let tABC = tAB | (UInt32(1) << UInt32(vc % 10))
                    let dABC = dAB | (UInt64(1) << UInt64(vc - va)) | (UInt64(1) << UInt64(vc - vb))
                    for d in (c + 1)..<31 {
                        let vd = d + 1
                        let mABCD = mABC | (UInt64(1) << UInt64(d))
                        let tABCD = tABC | (UInt32(1) << UInt32(vd % 10))
                        let dABCD = dABC
                            | (UInt64(1) << UInt64(vd - va))
                            | (UInt64(1) << UInt64(vd - vb))
                            | (UInt64(1) << UInt64(vd - vc))
                        for e in (d + 1)..<32 {
                            let ve = e + 1
                            let mABCDE = mABCD | (UInt64(1) << UInt64(e))
                            let tABCDE = tABCD | (UInt32(1) << UInt32(ve % 10))
                            let dABCDE = dABCD
                                | (UInt64(1) << UInt64(ve - va))
                                | (UInt64(1) << UInt64(ve - vb))
                                | (UInt64(1) << UInt64(ve - vc))
                                | (UInt64(1) << UInt64(ve - vd))
                            for f in (e + 1)..<33 {
                                let vf = f + 1
                                let bm = mABCDE | (UInt64(1) << UInt64(f))
                                let sumVal = va + vb + vc + vd + ve + vf
                                let spanVal = vf - va
                                let oddCnt = (bm & MacroLUT.oddMask).nonzeroBitCount
                                let bigCnt = (bm & MacroLUT.bigMask).nonzeroBitCount
                                let z1 = (bm & MacroLUT.z1Mask).nonzeroBitCount
                                let z2 = (bm & MacroLUT.z2Mask).nonzeroBitCount
                                let z3 = 6 - z1 - z2
                                let primeCnt = (bm & MacroLUT.primeMask).nonzeroBitCount
                                let adj = bm & (bm >> 1)
                                let consecGrp = (adj & ~(adj >> 1)).nonzeroBitCount
                                let dmask = dABCDE
                                    | (UInt64(1) << UInt64(vf - va))
                                    | (UInt64(1) << UInt64(vf - vb))
                                    | (UInt64(1) << UInt64(vf - vc))
                                    | (UInt64(1) << UInt64(vf - vd))
                                    | (UInt64(1) << UInt64(vf - ve))
                                let acVal = dmask.nonzeroBitCount - 5
                                let tmask = tABCDE | (UInt32(1) << UInt32(vf % 10))
                                let tailCnt = tmask.nonzeroBitCount

                                cSum[sumVal] += 1
                                cSpan[spanVal] += 1
                                cAC[acVal] += 1
                                cOdd[oddCnt] += 1
                                cBig[bigCnt] += 1
                                cPrime[primeCnt] += 1
                                cConsec[consecGrp] += 1
                                cTail[tailCnt] += 1
                                cZone[z1 * 100 + z2 * 10 + z3, default: 0] += 1
                                total += 1
                            }
                        }
                    }
                }
            }
        }

        // Hypergeom(33, 6, 6) 精确组合计数
        func comb(_ n: Int, _ k: Int) -> Double {
            if k < 0 || k > n { return 0.0 }
            if k == 0 || k == n { return 1.0 }
            let kk = min(k, n - k)
            var res = 1.0
            for i in 1...kk {
                res = res * Double(n - kk + i) / Double(i)
            }
            return res
        }
        let totalCombD = Double(total)
        let repCounts = (0...6).map { r in comb(6, r) * comb(27, 6 - r) }

        func normalizeArray(_ counts: [Int]) -> (nlp: [Double], probs: [Double]) {
            let maxC = Double(max(1, counts.max() ?? 1))
            let probs = counts.map { Double($0) / totalCombD }
            let nlp = counts.map { c -> Double in
                c > 0 ? log(Double(c) / maxC) : -15.0
            }
            return (nlp, probs)
        }

        let sRes = normalizeArray(cSum)
        let spRes = normalizeArray(cSpan)
        let acRes = normalizeArray(cAC)
        let odRes = normalizeArray(cOdd)
        let bgRes = normalizeArray(cBig)
        let prRes = normalizeArray(cPrime)
        let cnRes = normalizeArray(cConsec)
        let tlRes = normalizeArray(cTail)

        let maxRep = repCounts.max() ?? 1.0
        let repProbs = repCounts.map { $0 / totalCombD }
        let repNlp = repCounts.map { $0 > 0 ? log($0 / maxRep) : -15.0 }

        let maxZone = Double(cZone.values.max() ?? 1)
        var zNlp: [Int: Double] = [:]
        var zProbs: [Int: Double] = [:]
        for (k, v) in cZone {
            zNlp[k] = log(Double(v) / maxZone)
            zProbs[k] = Double(v) / totalCombD
        }

        self.totalCombinations = total
        self.nlpSum = sRes.nlp
        self.nlpSpan = spRes.nlp
        self.nlpAC = acRes.nlp
        self.nlpOdd = odRes.nlp
        self.nlpBig = bgRes.nlp
        self.nlpPrime = prRes.nlp
        self.nlpConsec = cnRes.nlp
        self.nlpTail = tlRes.nlp
        self.nlpRepeat = repNlp
        self.nlpZone = zNlp

        self.probSum = sRes.probs
        self.probSpan = spRes.probs
        self.probAC = acRes.probs
        self.probOdd = odRes.probs
        self.probBig = bgRes.probs
        self.probPrime = prRes.probs
        self.probConsec = cnRes.probs
        self.probTail = tlRes.probs
        self.probRepeat = repProbs
        self.probZone = zProbs
    }
}

/// 模块三：零分支 UInt64 位运算特征提取与逆 VIF 折扣结构似然评分
public enum MacroStructure {
    /// 传入 1-based 升序 6 个红球与 0-based 掩码
    @inline(__always)
    public static func extractMetrics(
        redsOneBased reds: [UInt8],
        mask bm: UInt64,
        prevMask: UInt64
    ) -> MacroMetrics {
        let a = Int(reds[0]), b = Int(reds[1]), c = Int(reds[2])
        let d = Int(reds[3]), e = Int(reds[4]), f = Int(reds[5])
        let sumVal = a + b + c + d + e + f
        let spanVal = f - a
        let oddCnt = (bm & MacroLUT.oddMask).nonzeroBitCount
        let bigCnt = (bm & MacroLUT.bigMask).nonzeroBitCount
        let z1 = (bm & MacroLUT.z1Mask).nonzeroBitCount
        let z2 = (bm & MacroLUT.z2Mask).nonzeroBitCount
        let z3 = 6 - z1 - z2
        let primeCnt = (bm & MacroLUT.primeMask).nonzeroBitCount
        let repCnt = (bm & prevMask).nonzeroBitCount

        let adj = bm & (bm >> 1)
        let consecPairs = adj.nonzeroBitCount
        let consecGrp = (adj & ~(adj >> 1)).nonzeroBitCount

        var dmask: UInt64 = (UInt64(1) << UInt64(b - a))
            | (UInt64(1) << UInt64(c - a))
            | (UInt64(1) << UInt64(d - a))
            | (UInt64(1) << UInt64(e - a))
            | (UInt64(1) << UInt64(f - a))
        dmask |= (UInt64(1) << UInt64(c - b))
            | (UInt64(1) << UInt64(d - b))
            | (UInt64(1) << UInt64(e - b))
            | (UInt64(1) << UInt64(f - b))
        dmask |= (UInt64(1) << UInt64(d - c))
            | (UInt64(1) << UInt64(e - c))
            | (UInt64(1) << UInt64(f - c))
            | (UInt64(1) << UInt64(e - d))
            | (UInt64(1) << UInt64(f - d))
            | (UInt64(1) << UInt64(f - e))
        let acVal = dmask.nonzeroBitCount - 5

        var tmask: UInt32 = (UInt32(1) << UInt32(a % 10))
            | (UInt32(1) << UInt32(b % 10))
            | (UInt32(1) << UInt32(c % 10))
        tmask |= (UInt32(1) << UInt32(d % 10))
            | (UInt32(1) << UInt32(e % 10))
            | (UInt32(1) << UInt32(f % 10))
        let distinctTails = tmask.nonzeroBitCount

        return MacroMetrics(
            sum: sumVal,
            ac: acVal,
            span: spanVal,
            oddCount: oddCnt,
            bigCount: bigCnt,
            zone1: z1,
            zone2: z2,
            zone3: z3,
            primeLotteryCount: primeCnt,
            consecGroups: consecGrp,
            consecPairs: consecPairs,
            distinctTails: distinctTails,
            repeatCount: repCnt
        )
    }

    @inline(__always)
    public static func structureScore(
        metrics m: MacroMetrics,
        lut: MacroLUT = .shared
    ) -> Double {
        0.08 * lut.nlpSum[m.sum]
            + 0.08 * lut.nlpBig[m.bigCount]
            + 0.10 * (lut.nlpZone[m.zoneKey] ?? -12.0)
            + 0.11 * lut.nlpSpan[m.span]
            + 0.13 * lut.nlpAC[m.ac]
            + 0.10 * lut.nlpOdd[m.oddCount]
            + 0.09 * lut.nlpPrime[m.primeLotteryCount]
            + 0.11 * lut.nlpConsec[m.consecGroups]
            + 0.11 * lut.nlpTail[m.distinctTails]
            + 0.09 * lut.nlpRepeat[m.repeatCount]
    }

    @inline(__always)
    public static func structureScore(
        redsOneBased reds: [UInt8],
        mask bm: UInt64,
        prevMask: UInt64,
        lut: MacroLUT = .shared
    ) -> Double {
        let m = extractMetrics(redsOneBased: reds, mask: bm, prevMask: prevMask)
        return structureScore(metrics: m, lut: lut)
    }

    /// 自选号码数学体检报告
    public static func inspectTicket(
        redsOneBased reds: [UInt8],
        blueOneBased blue: UInt8,
        historyDescending: [DrawRecord]
    ) -> TicketInspectionReport {
        let sortedReds = reds.sorted()
        let bm = DrawRecord(issue: "inspect", date: "", reds: sortedReds, blue: blue).redMask
        let prevMask = historyDescending.first?.redMask ?? 0
        let histExactSet = Set(historyDescending.map(\.redMask))
        let matched = historyDescending.filter { $0.redMask == bm }.map(\.issue)

        let m = extractMetrics(redsOneBased: sortedReds, mask: bm, prevMask: prevMask)
        let lut = MacroLUT.shared
        let sScore = structureScore(metrics: m, lut: lut)
        let evRes = AntiCrowdingEV.evaluate(
            redsOneBased: sortedReds,
            redMask: bm,
            blueOneBased: blue,
            prevMask: prevMask,
            histExactSet: histExactSet
        )

        let items: [MetricDiagnosticItem] = [
            MetricDiagnosticItem(
                name: "和值",
                valueDisplay: "\(m.sum)",
                exactProbabilityPct: lut.probSum[m.sum] * 100.0,
                recommendationRange: "73 – 131",
                isInCoreZone: (73...131).contains(m.sum)
            ),
            MetricDiagnosticItem(
                name: "AC 值",
                valueDisplay: "\(m.ac)",
                exactProbabilityPct: lut.probAC[m.ac] * 100.0,
                recommendationRange: "6 – 10",
                isInCoreZone: m.ac >= 6
            ),
            MetricDiagnosticItem(
                name: "跨度",
                valueDisplay: "\(m.span)",
                exactProbabilityPct: lut.probSpan[m.span] * 100.0,
                recommendationRange: "18 – 31",
                isInCoreZone: (18...31).contains(m.span)
            ),
            MetricDiagnosticItem(
                name: "奇偶比",
                valueDisplay: m.oddEvenString,
                exactProbabilityPct: lut.probOdd[m.oddCount] * 100.0,
                recommendationRange: "2:4 / 3:3 / 4:2",
                isInCoreZone: (2...4).contains(m.oddCount)
            ),
            MetricDiagnosticItem(
                name: "大小比",
                valueDisplay: m.bigSmallString,
                exactProbabilityPct: lut.probBig[m.bigCount] * 100.0,
                recommendationRange: "2:4 / 3:3 / 4:2",
                isInCoreZone: (2...4).contains(m.bigCount)
            ),
            MetricDiagnosticItem(
                name: "三区比",
                valueDisplay: m.zoneString,
                exactProbabilityPct: (lut.probZone[m.zoneKey] ?? 0.0) * 100.0,
                recommendationRange: "{3,2,1} / 2:2:2 / {4,1,1}",
                isInCoreZone: max(m.zone1, m.zone2, m.zone3) <= 4
            ),
            MetricDiagnosticItem(
                name: "质合比(中彩网)",
                valueDisplay: "\(m.primeLotteryCount):\(6 - m.primeLotteryCount)",
                exactProbabilityPct: lut.probPrime[m.primeLotteryCount] * 100.0,
                recommendationRange: "1:5 – 3:3",
                isInCoreZone: (1...3).contains(m.primeLotteryCount)
            ),
            MetricDiagnosticItem(
                name: "连号组数",
                valueDisplay: "\(m.consecGroups) 组",
                exactProbabilityPct: lut.probConsec[m.consecGroups] * 100.0,
                recommendationRange: "0 – 2 组",
                isInCoreZone: m.consecGroups <= 2
            ),
            MetricDiagnosticItem(
                name: "不同尾数",
                valueDisplay: "\(m.distinctTails) 尾",
                exactProbabilityPct: lut.probTail[m.distinctTails] * 100.0,
                recommendationRange: "4 – 6 尾",
                isInCoreZone: m.distinctTails >= 4
            ),
            MetricDiagnosticItem(
                name: "上期重号",
                valueDisplay: "\(m.repeatCount) 枚",
                exactProbabilityPct: lut.probRepeat[m.repeatCount] * 100.0,
                recommendationRange: "0 – 2 枚",
                isInCoreZone: m.repeatCount <= 2
            )
        ]

        var advice: [String] = []
        if !matched.isEmpty {
            advice.append("⚠️ 历史曾完整开出过相同红球（第 \(matched.joined(separator: "、")) 期），重撞守号极多，强烈建议替换至少 2 球。")
        }
        if evRes.breakdown.calendarPenalty > 0.30 {
            advice.append("建议纳入 32 或 33 号红球（或 13–16 号蓝球），跳出 1–31 生日区间以减少撞号平分。")
        }
        if evRes.breakdown.entropyDeficit > 0.15 || m.ac <= 4 {
            advice.append("差值分布偏规则（AC=\(m.ac)），可能存在等差或对称结构，建议微调打破间距对称性。")
        }
        if evRes.breakdown.culturalPenalty > 0.15 {
            advice.append("含较多 6/7/8/9 幸运尾数，可适度替换为 4 尾或 0 尾冷门尾数提升期望奖金。")
        }
        if advice.isEmpty {
            advice.append("宏观形态处于核心高密区，且差值熵与反大众拥挤表现优异，可作为高质量备选。")
        }

        return TicketInspectionReport(
            reds: sortedReds,
            blue: blue,
            isHistoricalExactMatch: !matched.isEmpty,
            matchedIssues: matched,
            macroMetrics: m,
            structureScore: sScore,
            antiCrowdingScore: evRes.score,
            antiCrowdingBreakdown: evRes.breakdown,
            diagnosticItems: items,
            adviceList: advice
        )
    }
}
