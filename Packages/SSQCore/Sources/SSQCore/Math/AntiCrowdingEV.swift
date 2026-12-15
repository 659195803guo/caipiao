import Foundation

public struct AntiCrowdingBreakdown: Codable, Sendable, Equatable {
    public let diffEntropyBits: Double
    public let normalizedEntropy: Double
    public let entropyDeficit: Double
    public let calendarPenalty: Double
    public let culturalPenalty: Double
    public let geometryPenalty: Double
    public let historicalPenalty: Double
    public let primeOverSelectionPenalty: Double
    public let crowdIndex: Double
    public let maxAP: Int
    public let maxConsec: Int
    public let mirrorPairs: Int
    public let mathPrimeCount: Int
}

public struct AntiCrowdingResult: Codable, Sendable, Equatable {
    public let score: Double
    public let breakdown: AntiCrowdingBreakdown
}

public struct EVSimulationResult: Codable, Sendable, Equatable {
    public let totalCrowdingMultiplier: Double
    public let manualCrowdingMultiplier: Double
    public let expectedFirstPrizeWinners: Double
    public let expectedSecondPrizeWinners: Double
    public let fixedPrizeEV: Double
    public let firstPrizeAfterTaxEV: Double
    public let secondPrizeAfterTaxEV: Double
    public let totalAfterTaxEV: Double
    public let afterTaxReturnRatePct: Double
    public let uniformRandomEV: Double
    public let relativeEdgeVsRandomPct: Double
    public let expectedSecondPrizeNetWhenWin: Double
}

/// 模块四：博弈论「反大众拥挤」与 2026 平分制税后 EV 精确引擎
public enum AntiCrowdingEV {
    public static let totalSpace: Double = 17_721_088.0
    public static let pFirst: Double = 1.0 / totalSpace
    public static let pSecond: Double = 15.0 / totalSpace

    public static func evaluate(
        redsOneBased reds: [UInt8],
        redMask: UInt64,
        blueOneBased blue: UInt8,
        prevMask: UInt64,
        histExactSet: Set<UInt64>
    ) -> AntiCrowdingResult {
        let r = reds.map { Int($0) }
        let b = Int(blue)

        // 1. 15 对两两差值频谱归一化香农熵（严禁使用相邻间距熵）
        var diffCounts = [Int](repeating: 0, count: 33)
        for i in 0..<6 {
            for j in (i + 1)..<6 {
                diffCounts[r[j] - r[i]] += 1
            }
        }
        var hDiff = 0.0
        for c in diffCounts where c > 0 {
            let p = Double(c) / 15.0
            hDiff -= p * log2(p)
        }
        let normEntropy = hDiff / log2(15.0)
        let entDeficit = max(0.0, 1.0 - normEntropy)

        // 2. 日历/生日、中华尾数、数学 11 质数（严格不含 01）
        var nMonth = 0
        var nNonCal = 0
        var nLucky = 0
        var nCold = 0
        let nMathPrime = (redMask & PrimeConvention.mathematical.bitmask).nonzeroBitCount

        for x in r {
            if x <= 12 { nMonth += 1 }
            if x >= 32 { nNonCal += 1 }
            let tail = x % 10
            if tail == 6 || tail == 7 || tail == 8 || tail == 9 {
                nLucky += 1
            } else if tail == 4 || tail == 0 {
                nCold += 1
            }
        }

        let pCal = max(
            0.0,
            (r[5] <= 31 ? 0.35 : 0.0)
                + 0.15 * Double(max(0, nMonth - 2))
                + (b <= 12 ? 0.20 : 0.0)
                - 0.15 * Double(nNonCal)
        )

        let bCult: Double
        if [6, 7, 8, 9, 16].contains(b) {
            bCult = 1.0
        } else if [4, 10, 14].contains(b) {
            bCult = -0.5
        } else {
            bCult = 0.0
        }
        let pCult = max(
            0.0,
            0.12 * Double(max(0, nLucky - 2))
                - 0.10 * Double(nCold)
                + 0.12 * bCult
        )

        // 3. 几何模式：最长等差 L_ap、最长连号、镜像对称 (r_i + r_j == 34)、3区11列版面共线
        var maxAP = 2
        var nSym = 0
        var maxConsec = 1
        var curConsec = 1
        var col11 = [Int](repeating: 0, count: 11)
        var row11 = [Int](repeating: 0, count: 3)

        for i in 0..<6 {
            col11[(r[i] - 1) % 11] += 1
            row11[(r[i] - 1) / 11] += 1
            if i > 0 {
                curConsec = (r[i] == r[i - 1] + 1) ? (curConsec + 1) : 1
                if curConsec > maxConsec { maxConsec = curConsec }
            }
            for j in (i + 1)..<6 {
                if r[i] + r[j] == 34 { nSym += 1 }
                let d = r[j] - r[i]
                var len = 2
                var nxt = r[j] + d
                while nxt <= 33 && ((redMask & (UInt64(1) << UInt64(nxt - 1))) != 0) {
                    len += 1
                    nxt += d
                }
                if len > maxAP { maxAP = len }
            }
        }

        let pGeom = 0.30 * Double(max(0, maxAP - 2))
            + 0.25 * Double(max(0, maxConsec - 2))
            + 0.15 * Double(max(0, nSym - 1))
            + 0.20 * Double(max(0, (col11.max() ?? 0) - 2))
            + 0.30 * Double(max(0, (row11.max() ?? 0) - 4))

        // 4. 历史原号复制、上期追号、数学质数过选
        let prevOverlap = (redMask & prevMask).nonzeroBitCount
        let pHist = (histExactSet.contains(redMask) ? 1.50 : 0.0)
            + (prevOverlap >= 3 ? 0.25 * Double(prevOverlap - 2) : 0.0)
        let pPrime = 0.10 * Double(max(0, nMathPrime - 3))

        let crowdIdx = 1.20 * entDeficit
            + 1.00 * pCal
            + 0.80 * pCult
            + 1.00 * pGeom
            + 1.00 * pHist
            + 0.50 * pPrime

        let score = 100.0 * exp(-crowdIdx)
        return AntiCrowdingResult(
            score: score,
            breakdown: AntiCrowdingBreakdown(
                diffEntropyBits: hDiff,
                normalizedEntropy: normEntropy,
                entropyDeficit: entDeficit,
                calendarPenalty: pCal,
                culturalPenalty: pCult,
                geometryPenalty: pGeom,
                historicalPenalty: pHist,
                primeOverSelectionPenalty: pPrime,
                crowdIndex: crowdIdx,
                maxAP: maxAP,
                maxConsec: maxConsec,
                mirrorPairs: nSym,
                mathPrimeCount: nMathPrime
            )
        )
    }

    /// 便捷入口（直接返回 0...100 分）
    @inline(__always)
    public static func score(
        redsOneBased reds: [UInt8],
        redMask: UInt64,
        blueOneBased blue: UInt8,
        prevMask: UInt64,
        histExactSet: Set<UInt64>
    ) -> Double {
        evaluate(
            redsOneBased: reds,
            redMask: redMask,
            blueOneBased: blue,
            prevMask: prevMask,
            histExactSet: histExactSet
        ).score
    }

    /// 将 AntiCrowdingScore (0..100) 映射为近似自选人群拥挤倍数 kappa_man
    public static func estimatedManualCrowdingMultiplier(antiCrowdingScore: Double) -> Double {
        // 50,000 次随机基准中位数 42.91 -> kappa_man ≈ 1.0；100 分 -> ~0.05；5 分 -> ~20+
        let centered = (42.91 - antiCrowdingScore) / 14.0
        return max(0.05, min(50.0, exp(centered)))
    }

    /// 2026 双色球新规税后平分期望收益（EV）精确泊松仿真
    public static func simulateAfterTaxEV(
        antiCrowdingScore: Double,
        salesYuan: Double = 350_000_000.0,
        poolAmountYuan: Double = 1_200_000_000.0,
        isSpecialProvisionActive: Bool = false,
        quickPickShare: Double = 0.55
    ) -> EVSimulationResult {
        let kappaMan = estimatedManualCrowdingMultiplier(antiCrowdingScore: antiCrowdingScore)
        let eval = computeSingleEV(
            kappaMan: kappaMan,
            salesYuan: salesYuan,
            poolAmountYuan: poolAmountYuan,
            isSpecialProvisionActive: isSpecialProvisionActive,
            quickPickShare: quickPickShare
        )
        let uniform = computeSingleEV(
            kappaMan: 1.0,
            salesYuan: salesYuan,
            poolAmountYuan: poolAmountYuan,
            isSpecialProvisionActive: isSpecialProvisionActive,
            quickPickShare: quickPickShare
        )
        let edgePct = uniform.totalEV > 0 ? ((eval.totalEV - uniform.totalEV) / uniform.totalEV) * 100.0 : 0.0

        return EVSimulationResult(
            totalCrowdingMultiplier: eval.kappaTot,
            manualCrowdingMultiplier: kappaMan,
            expectedFirstPrizeWinners: eval.lambda1,
            expectedSecondPrizeWinners: eval.lambda2,
            fixedPrizeEV: eval.fixedEV,
            firstPrizeAfterTaxEV: eval.ev1,
            secondPrizeAfterTaxEV: eval.ev2,
            totalAfterTaxEV: eval.totalEV,
            afterTaxReturnRatePct: (eval.totalEV / 2.0) * 100.0,
            uniformRandomEV: uniform.totalEV,
            relativeEdgeVsRandomPct: edgePct,
            expectedSecondPrizeNetWhenWin: eval.condSecondNet
        )
    }

    private static func computeSingleEV(
        kappaMan: Double,
        salesYuan: Double,
        poolAmountYuan: Double,
        isSpecialProvisionActive: Bool,
        quickPickShare: Double
    ) -> (kappaTot: Double, lambda1: Double, lambda2: Double, fixedEV: Double, ev1: Double, ev2: Double, totalEV: Double, condSecondNet: Double) {
        let bets = salesYuan / 2.0
        let totalReturnPool = salesYuan * 0.49
        let fixedEV = isSpecialProvisionActive ? 0.733905 : 0.486314
        let floatingPool = max(0.0, totalReturnPool - bets * fixedEV)

        let qp = max(0.0, min(1.0, quickPickShare))
        let kappaTot = qp + (1.0 - qp) * kappaMan
        let lambda1 = bets * pFirst * kappaTot
        let lambda2 = bets * pSecond * kappaTot

        func tax(_ gross: Double) -> Double {
            gross > 10_000.0 ? gross * 0.80 : gross
        }

        // 泊松分布截断求和 (覆盖 > 99.999999% 质量)
        func poissonSum(lambda: Double, payoff: (Int) -> Double) -> Double {
            let maxK = max(80, Int(lambda + 10.0 * sqrt(max(1.0, lambda)) + 20.0))
            var prob = exp(-lambda)
            var acc = 0.0
            for k in 0...maxK {
                if prob > 1e-18 {
                    acc += prob * payoff(k + 1)
                }
                prob *= lambda / Double(k + 1)
                if k > Int(lambda) && prob < 1e-18 { break }
            }
            return acc
        }

        let condFirstNet = poissonSum(lambda: lambda1) { w in
            let wD = Double(w)
            let gross: Double
            if isSpecialProvisionActive {
                let part1 = min(5_000_000.0, poolAmountYuan / wD)
                let part2 = min(5_000_000.0, (0.20 * floatingPool) / wD)
                gross = min(part1 + part2, 100_000_000.0 / wD)
            } else {
                let capPerBet: Double = poolAmountYuan >= 100_000_000.0 ? 10_000_000.0 : 5_000_000.0
                let share = (poolAmountYuan + 0.75 * floatingPool) / wD
                gross = min(capPerBet, min(share, 100_000_000.0 / wD))
            }
            return tax(gross)
        }

        let condSecondNet = poissonSum(lambda: lambda2) { w in
            let wD = Double(w)
            let secondPool = isSpecialProvisionActive ? (0.80 * floatingPool) : (0.25 * floatingPool)
            let raw = max(6_000.0, secondPool / wD)
            let gross = min(raw, 70_000_000.0 / wD)
            return tax(gross)
        }

        let ev1 = pFirst * condFirstNet
        let ev2 = pSecond * condSecondNet
        return (kappaTot, lambda1, lambda2, fixedEV, ev1, ev2, fixedEV + ev1 + ev2, condSecondNet)
    }
}
