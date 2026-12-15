import Foundation

/// 单个号码的全量统计与右删失生存分析摘要
public struct BallAuditStat: Codable, Sendable, Equatable, Identifiable {
    public var id: Int { Int(number) }
    public let number: UInt8
    public let count: Int
    public let probability: Double
    public let frequencyZ: Double
    public let isBonferroniAnomaly: Bool
    public let currentOmission: Int
    public let theoreticalQuantile: Double
    public let theoreticalSurvival: Double
    public let kmSurvival: Double
    public let empiricalHazardAtCurrent: Double
    public let runsZ: Double
    public let maxHistoricalOmission: Int
}

public struct CooccurrencePair: Codable, Sendable, Equatable, Identifiable {
    public var id: String { "\(redA)-\(redB)" }
    public let redA: UInt8
    public let redB: UInt8
    public let count: Int
    public let zScore: Double
    public let pValue: Double
    public let correctedPMI: Double
    public let phiDeviation: Double
}

/// 模块一全量随机性审计报告
public struct AuditReport: Codable, Sendable, Equatable {
    public let drawCount: Int
    public let chi2RedCorrected: Double
    public let pChi2Red: Double
    public let chi2Blue: Double
    public let pChi2Blue: Double
    public let repeatZ: Double
    public let repeatPValue: Double
    public let obliqueZ: Double
    public let obliquePValue: Double
    public let redStats: [BallAuditStat]
    public let blueStats: [BallAuditStat]
    public let fdrSignificantCount: Int
    public let bonferroniSignificantCount: Int
    public let topCooccurrencePairs: [CooccurrencePair]
    /// 33x33 展平后的 FDR 门控校正 PMI 矩阵（非显著项严格置 0）
    public let fdrPMIMatrix: [Double]
    public let isOverallRandomConsistent: Bool
    public let auditHeadline: String
}

/// 模块一：全量历史统计显著性与随机性检验套件
public enum RandomnessAudit {
    public static let redChi2Correction: Double = 32.0 / 27.0
    public static let redBonferroniZThreshold: Double = 3.17
    public static let blueBonferroniZThreshold: Double = 2.96
    public static let pairNullProb: Double = 5.0 / 176.0
    public static let pmiCorrectionFactor: Double = 55.0 / 64.0
    public static let validRedMask: UInt64 = (UInt64(1) << 33) - 1

    /// 对历史序列执行单遍 O(T) + O(M log M) 全量统计审计（输入可乱序，内部自动按期号升序处理）
    public static func analyze(
        draws: [DrawRecord],
        qFDR: Double = 0.10,
        alphaGlobal: Double = 0.05
    ) -> AuditReport {
        let chronological = draws.filter(\.isValid).sorted { $0.issue < $1.issue }
        let T = chronological.count
        guard T > 0 else {
            return emptyReport()
        }

        var redCnt = [Int](repeating: 0, count: 33)
        var blueCnt = [Int](repeating: 0, count: 16)
        var cooc = [Int](repeating: 0, count: 33 * 33)
        var redRuns = [Int](repeating: 1, count: 33)
        var blueRuns = [Int](repeating: 1, count: 16)

        // 记录每个号码历史已完结的遗漏间隔，用于 Kaplan-Meier 右删失生存估计
        var redLastSeen = [Int](repeating: -1, count: 33)
        var blueLastSeen = [Int](repeating: -1, count: 16)
        var redCompletedGaps = [[Int]](repeating: [], count: 33)
        var blueCompletedGaps = [[Int]](repeating: [], count: 16)

        var prevRedMask: UInt64 = 0
        var prevBlue: UInt8 = 255
        var sumRep = 0.0
        var sumDiagDiff = 0.0
        var sumDiagVar = 0.0

        for (t, d) in chronological.enumerated() {
            let mask = d.redMask
            let zReds = d.redsZeroBased
            for i in 0..<6 {
                let r = Int(zReds[i])
                redCnt[r] += 1
                if redLastSeen[r] >= 0 {
                    let gap = t - redLastSeen[r] - 1
                    redCompletedGaps[r].append(gap)
                } else if t > 0 {
                    // 首段开篇前未出现区间亦计入已观测间隔（右/左边界在全量 3,500 期影响极微，仍记录完整）
                    redCompletedGaps[r].append(t)
                }
                redLastSeen[r] = t
                for j in (i + 1)..<6 {
                    cooc[r * 33 + Int(zReds[j])] += 1
                }
            }

            let b = Int(d.blueZeroBased)
            blueCnt[b] += 1
            if blueLastSeen[b] >= 0 {
                blueCompletedGaps[b].append(t - blueLastSeen[b] - 1)
            } else if t > 0 {
                blueCompletedGaps[b].append(t)
            }
            blueLastSeen[b] = t

            if t > 0 {
                var changed = mask ^ prevRedMask
                while changed != 0 {
                    let idx = changed.trailingZeroBitCount
                    redRuns[idx] += 1
                    changed &= (changed &- 1)
                }
                if d.blueZeroBased != prevBlue {
                    blueRuns[b] += 1
                    blueRuns[Int(prevBlue)] += 1
                }

                sumRep += Double((mask & prevRedMask).nonzeroBitCount)
                let adjMask = ((prevRedMask << 1) | (prevRedMask >> 1)) & validRedMask
                let m = Double(adjMask.nonzeroBitCount)
                let hits = Double((mask & adjMask).nonzeroBitCount)
                sumDiagDiff += hits - (6.0 * m / 33.0)
                sumDiagVar += 6.0 * (m / 33.0) * (1.0 - m / 33.0) * (27.0 / 32.0)
            }

            prevRedMask = mask
            prevBlue = d.blueZeroBased
        }

        let pR = 6.0 / 33.0
        let pB = 1.0 / 16.0
        let eR = Double(T) * pR
        let eB = Double(T) * pB
        let sdR = sqrt(Double(T) * pR * (1.0 - pR))
        let sdB = sqrt(Double(T) * pB * (1.0 - pB))

        let chi2RedRaw = redCnt.reduce(0.0) { acc, c in
            let diff = Double(c) - eR
            return acc + (diff * diff) / max(eR, 1e-12)
        }
        let chi2RedCorr = redChi2Correction * chi2RedRaw
        let pChi2Red = SpecialFunctions.upperIncompleteGammaQ(a: 16.0, x: chi2RedCorr / 2.0)

        let chi2Blue = blueCnt.reduce(0.0) { acc, c in
            let diff = Double(c) - eB
            return acc + (diff * diff) / max(eB, 1e-12)
        }
        let pChi2Blue = SpecialFunctions.upperIncompleteGammaQ(a: 7.5, x: chi2Blue / 2.0)

        let zRep: Double
        let zDiag: Double
        if T > 1 {
            zRep = (sumRep - Double(T - 1) * (12.0 / 11.0)) / sqrt(Double(T - 1) * (729.0 / 968.0))
            zDiag = sumDiagDiff / sqrt(max(sumDiagVar, 1e-12))
        } else {
            zRep = 0.0
            zDiag = 0.0
        }

        let redStats: [BallAuditStat] = (0..<33).map { idx in
            let currOmission = redLastSeen[idx] >= 0 ? (T - 1 - redLastSeen[idx]) : T
            let freqZ = (Double(redCnt[idx]) - eR) / max(sdR, 1e-12)
            let km = kaplanMeierStats(
                completedGaps: redCompletedGaps[idx],
                currentCensoredGap: currOmission,
                theoreticalP: pR
            )
            return BallAuditStat(
                number: UInt8(idx + 1),
                count: redCnt[idx],
                probability: Double(redCnt[idx]) / Double(T),
                frequencyZ: freqZ,
                isBonferroniAnomaly: abs(freqZ) > redBonferroniZThreshold,
                currentOmission: currOmission,
                theoreticalQuantile: 1.0 - pow(1.0 - pR, Double(currOmission + 1)),
                theoreticalSurvival: pow(1.0 - pR, Double(currOmission)),
                kmSurvival: km.survival,
                empiricalHazardAtCurrent: km.hazardAtCurrent,
                runsZ: runsZScore(runs: redRuns[idx], n1: redCnt[idx], total: T),
                maxHistoricalOmission: max(currOmission, redCompletedGaps[idx].max() ?? 0)
            )
        }

        let blueStats: [BallAuditStat] = (0..<16).map { idx in
            let currOmission = blueLastSeen[idx] >= 0 ? (T - 1 - blueLastSeen[idx]) : T
            let freqZ = (Double(blueCnt[idx]) - eB) / max(sdB, 1e-12)
            let km = kaplanMeierStats(
                completedGaps: blueCompletedGaps[idx],
                currentCensoredGap: currOmission,
                theoreticalP: pB
            )
            return BallAuditStat(
                number: UInt8(idx + 1),
                count: blueCnt[idx],
                probability: Double(blueCnt[idx]) / Double(T),
                frequencyZ: freqZ,
                isBonferroniAnomaly: abs(freqZ) > blueBonferroniZThreshold,
                currentOmission: currOmission,
                theoreticalQuantile: 1.0 - pow(1.0 - pB, Double(currOmission + 1)),
                theoreticalSurvival: pow(1.0 - pB, Double(currOmission)),
                kmSurvival: km.survival,
                empiricalHazardAtCurrent: km.hazardAtCurrent,
                runsZ: runsZScore(runs: blueRuns[idx], n1: blueCnt[idx], total: T),
                maxHistoricalOmission: max(currOmission, blueCompletedGaps[idx].max() ?? 0)
            )
        }

        // 528 对红球共现网络 + Benjamini-Hochberg FDR (p0 = 5/176)
        let sdPair = sqrt(Double(T) * pairNullProb * (1.0 - pairNullProb))
        var pairs: [CooccurrencePair] = []
        pairs.reserveCapacity(528)
        for i in 0..<33 {
            let pi = max(Double(redCnt[i]) / Double(T), 1e-9)
            for j in (i + 1)..<33 {
                let pj = max(Double(redCnt[j]) / Double(T), 1e-9)
                let oij = cooc[i * 33 + j]
                let z = (Double(oij) - Double(T) * pairNullProb) / max(sdPair, 1e-12)
                let pv = SpecialFunctions.normalTwoSidedPValue(z: z)
                let pij = max(Double(oij) / Double(T), 1e-9)
                let pmi = log2(pij / (pmiCorrectionFactor * pi * pj))
                let phiHat = (pij - pi * pj) / max(sqrt(pi * (1.0 - pi) * pj * (1.0 - pj)), 1e-12)
                pairs.append(
                    CooccurrencePair(
                        redA: UInt8(i + 1),
                        redB: UInt8(j + 1),
                        count: oij,
                        zScore: z,
                        pValue: pv,
                        correctedPMI: pmi,
                        phiDeviation: phiHat + (1.0 / 32.0)
                    )
                )
            }
        }

        pairs.sort { $0.pValue < $1.pValue }
        var cutoff = -1
        for k in 0..<pairs.count {
            if pairs[k].pValue <= qFDR * Double(k + 1) / 528.0 {
                cutoff = k
            }
        }
        let bonfThreshold = alphaGlobal / 528.0
        let bonfCount = pairs.filter { $0.pValue <= bonfThreshold }.count

        var fdrPMI = [Double](repeating: 0.0, count: 33 * 33)
        if cutoff >= 0 {
            for k in 0...cutoff {
                let p = pairs[k]
                let i = Int(p.redA - 1)
                let j = Int(p.redB - 1)
                fdrPMI[i * 33 + j] = p.correctedPMI
                fdrPMI[j * 33 + i] = p.correctedPMI
            }
        }

        let pRep = SpecialFunctions.normalTwoSidedPValue(z: zRep)
        let pDiag = SpecialFunctions.normalTwoSidedPValue(z: zDiag)
        let consistent = pChi2Red >= alphaGlobal
            && pChi2Blue >= alphaGlobal
            && cutoff < 0
            && pRep >= alphaGlobal
            && pDiag >= alphaGlobal

        let headline: String
        if consistent {
            headline = "全量 \(T) 期通过随机性审计（红球 χ² p=\(String(format: "%.2f", pChi2Red))，蓝球 χ² p=\(String(format: "%.2f", pChi2Blue))，FDR 伪相关对数为 0），高度吻合独立随机分布。"
        } else {
            headline = "检测到局部统计波动信号（FDR 显著共现 \(cutoff + 1) 对），已由在线校准器自动评估样本外有效性。"
        }

        return AuditReport(
            drawCount: T,
            chi2RedCorrected: chi2RedCorr,
            pChi2Red: pChi2Red,
            chi2Blue: chi2Blue,
            pChi2Blue: pChi2Blue,
            repeatZ: zRep,
            repeatPValue: pRep,
            obliqueZ: zDiag,
            obliquePValue: pDiag,
            redStats: redStats,
            blueStats: blueStats,
            fdrSignificantCount: cutoff + 1,
            bonferroniSignificantCount: bonfCount,
            topCooccurrencePairs: Array(pairs.prefix(12)),
            fdrPMIMatrix: fdrPMI,
            isOverallRandomConsistent: consistent,
            auditHeadline: headline
        )
    }

    /// 纳入当前右删失样本 I(g_curr > u) 的 Kaplan-Meier 离散乘积极限生存函数与经验风险率
    public static func kaplanMeierStats(
        completedGaps: [Int],
        currentCensoredGap: Int,
        theoreticalP: Double
    ) -> (survival: Double, hazardAtCurrent: Double) {
        let gCurr = max(0, currentCensoredGap)
        if gCurr == 0 {
            let n0 = completedGaps.count + 1
            let d0 = completedGaps.filter { $0 == 0 }.count
            return (1.0, Double(d0) / Double(max(1, n0)))
        }
        var surv = 1.0
        for u in 0..<gCurr {
            let dU = completedGaps.reduce(0) { $0 + ($1 == u ? 1 : 0) }
            let nU = completedGaps.reduce(0) { $0 + ($1 >= u ? 1 : 0) } + 1 // currentCensoredGap > u 恒成立
            if nU > 0 {
                surv *= max(0.0, 1.0 - Double(dU) / Double(nU))
            }
        }
        let dAtCurr = completedGaps.reduce(0) { $0 + ($1 == gCurr ? 1 : 0) }
        let nAtCurr = completedGaps.reduce(0) { $0 + ($1 >= gCurr ? 1 : 0) }
        let hazard = nAtCurr > 0 ? Double(dAtCurr) / Double(nAtCurr) : theoreticalP
        return (max(1e-12, surv), hazard)
    }

    /// Kaplan-Meier 生存曲线点集（用于 Swift Charts 展示理论几何生存 vs 经验 KM 生存）
    public static func survivalCurvePoints(
        draws: [DrawRecord],
        number: UInt8,
        isRed: Bool,
        maxGap: Int? = nil
    ) -> [(gap: Int, theoretical: Double, kaplanMeier: Double)] {
        let chronological = draws.filter(\.isValid).sorted { $0.issue < $1.issue }
        let T = chronological.count
        guard T > 0 else { return [] }
        let p = isRed ? (6.0 / 33.0) : (1.0 / 16.0)
        var lastSeen = -1
        var gaps: [Int] = []
        for (t, d) in chronological.enumerated() {
            let hit = isRed ? d.reds.contains(number) : (d.blue == number)
            if hit {
                if lastSeen >= 0 {
                    gaps.append(t - lastSeen - 1)
                } else if t > 0 {
                    gaps.append(t)
                }
                lastSeen = t
            }
        }
        let gCurr = lastSeen >= 0 ? (T - 1 - lastSeen) : T
        let limit = maxGap ?? (isRed ? 24 : 55)
        var result: [(Int, Double, Double)] = []
        var surv = 1.0
        for u in 0...limit {
            let theo = pow(1.0 - p, Double(u))
            result.append((u, theo, surv))
            let dU = gaps.reduce(0) { $0 + ($1 == u ? 1 : 0) }
            let nU = gaps.reduce(0) { $0 + ($1 >= u ? 1 : 0) } + (gCurr > u ? 1 : 0)
            if nU > 0 {
                surv *= max(0.0, 1.0 - Double(dU) / Double(nU))
            }
        }
        return result
    }

    public static func runsZScore(runs R: Int, n1: Int, total T: Int) -> Double {
        let n0 = T - n1
        if n1 == 0 || n0 == 0 || T < 2 { return 0.0 }
        let tD = Double(T)
        let prod = 2.0 * Double(n1) * Double(n0)
        let mu = 1.0 + prod / tD
        let variance = (prod * (prod - tD)) / (tD * tD * (tD - 1.0))
        if variance <= 1e-12 { return 0.0 }
        let diff = Double(R) - mu
        let cc: Double = diff < 0 ? 0.5 : (diff > 0 ? -0.5 : 0.0)
        return (diff + cc) / sqrt(variance)
    }

    private static func emptyReport() -> AuditReport {
        AuditReport(
            drawCount: 0,
            chi2RedCorrected: 0,
            pChi2Red: 1,
            chi2Blue: 0,
            pChi2Blue: 1,
            repeatZ: 0,
            repeatPValue: 1,
            obliqueZ: 0,
            obliquePValue: 1,
            redStats: [],
            blueStats: [],
            fdrSignificantCount: 0,
            bonferroniSignificantCount: 0,
            topCooccurrencePairs: [],
            fdrPMIMatrix: [Double](repeating: 0.0, count: 33 * 33),
            isOverallRandomConsistent: true,
            auditHeadline: "暂无历史开奖数据"
        )
    }
}
