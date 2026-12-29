import Foundation

public enum SnapshotGroup: String, Codable, Sendable, Equatable {
    case optimal
    case shadowChallenger
    case style
    case randomControl
}

public struct SnapshotTicket: Codable, Sendable, Equatable, Identifiable {
    public let id: UUID
    public let group: SnapshotGroup
    public let style: RecommendationStyle?
    public let shadowArm: ShadowArmID?
    public let rank: Int
    public let reds: [UInt8]
    public let blue: UInt8
    public let antiCrowdingScore: Double
    public let structureScore: Double
    public let modeledPostTaxEV: Double

    private enum CodingKeys: String, CodingKey {
        case id, group, style, shadowArm, rank, reds, blue, antiCrowdingScore, structureScore, modeledPostTaxEV
    }

    public init(
        id: UUID = UUID(),
        group: SnapshotGroup,
        style: RecommendationStyle? = nil,
        shadowArm: ShadowArmID? = nil,
        rank: Int,
        reds: [UInt8],
        blue: UInt8,
        antiCrowdingScore: Double,
        structureScore: Double,
        modeledPostTaxEV: Double
    ) {
        self.id = id
        self.group = group
        self.style = style
        self.shadowArm = shadowArm
        self.rank = rank
        self.reds = reds.sorted()
        self.blue = blue
        self.antiCrowdingScore = antiCrowdingScore
        self.structureScore = structureScore
        self.modeledPostTaxEV = modeledPostTaxEV
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(UUID.self, forKey: .id)
        self.group = try c.decode(SnapshotGroup.self, forKey: .group)
        self.style = try c.decodeIfPresent(RecommendationStyle.self, forKey: .style)
        self.shadowArm = try c.decodeIfPresent(ShadowArmID.self, forKey: .shadowArm)
        self.rank = try c.decode(Int.self, forKey: .rank)
        self.reds = try c.decode([UInt8].self, forKey: .reds).sorted()
        self.blue = try c.decode(UInt8.self, forKey: .blue)
        self.antiCrowdingScore = try c.decode(Double.self, forKey: .antiCrowdingScore)
        self.structureScore = try c.decode(Double.self, forKey: .structureScore)
        self.modeledPostTaxEV = try c.decode(Double.self, forKey: .modeledPostTaxEV)
    }

    public var redMask: UInt64 {
        var m: UInt64 = 0
        for r in reds where r >= 1 && r <= 33 {
            m |= (UInt64(1) << UInt64(r - 1))
        }
        return m
    }

    public var formattedString: String {
        let rStr = reds.map { String(format: "%02d", $0) }.joined(separator: " ")
        return "\(rStr) + \(String(format: "%02d", blue))"
    }
}

public struct DrawDEFFSummary: Codable, Sendable, Equatable {
    public let avgSharedRed: Double
    public let deffRed: Double
    public let essRed: Double
    public let deffWin: Double
    public let essWin: Double

    public init(
        avgSharedRed: Double = 0.0,
        deffRed: Double = 1.0,
        essRed: Double = 20.0,
        deffWin: Double = 1.0,
        essWin: Double = 20.0
    ) {
        self.avgSharedRed = avgSharedRed
        self.deffRed = deffRed
        self.essRed = essRed
        self.deffWin = deffWin
        self.essWin = essWin
    }

    public static let empty = DrawDEFFSummary()
}

/// 每期不可篡改的期前推荐与机选对照快照
public struct RecommendationSnapshot: Codable, Sendable, Equatable, Identifiable {
    public var id: String { targetIssue }
    public let targetIssue: String
    public var capturedAt: Date
    public var policyVersionTag: String
    public var tunerVersionTag: String
    public var isSpecialProvisionActive: Bool
    public var poolAmountAtCapture: Double?
    public var promoRuleID: String?
    public var redProbs: [Double]
    public var blueProbs: [Double]
    public var styleWeightsAtCapture: [String: Double]
    public var tickets: [SnapshotTicket]
    public var purchasedTicketIDs: [UUID]
    public var isFrozen: Bool
    public var frozenAt: Date?
    public var randomSeed: UInt64
    public var snapshotDigest: String
    public var deffSummary: DrawDEFFSummary

    public init(
        targetIssue: String,
        capturedAt: Date = Date(),
        policyVersionTag: String,
        tunerVersionTag: String,
        isSpecialProvisionActive: Bool,
        poolAmountAtCapture: Double? = nil,
        promoRuleID: String? = nil,
        redProbs: [Double],
        blueProbs: [Double],
        styleWeightsAtCapture: [String: Double],
        tickets: [SnapshotTicket],
        purchasedTicketIDs: [UUID] = [],
        isFrozen: Bool = false,
        frozenAt: Date? = nil,
        randomSeed: UInt64,
        snapshotDigest: String = "",
        deffSummary: DrawDEFFSummary? = nil
    ) {
        self.targetIssue = targetIssue
        self.capturedAt = capturedAt
        self.policyVersionTag = policyVersionTag
        self.tunerVersionTag = tunerVersionTag
        self.isSpecialProvisionActive = isSpecialProvisionActive
        self.poolAmountAtCapture = poolAmountAtCapture
        self.promoRuleID = promoRuleID
        self.redProbs = redProbs
        self.blueProbs = blueProbs
        self.styleWeightsAtCapture = styleWeightsAtCapture
        self.tickets = tickets
        self.purchasedTicketIDs = purchasedTicketIDs
        self.isFrozen = isFrozen
        self.frozenAt = frozenAt
        self.randomSeed = randomSeed
        self.deffSummary = deffSummary ?? Self.computeDEFF(
            tickets: tickets.filter { $0.group == .style },
            isSpecialProvisionActive: isSpecialProvisionActive
        )
        self.snapshotDigest = snapshotDigest
        if self.snapshotDigest.isEmpty {
            self.snapshotDigest = computeDigest()
        }
    }

    public var optimalTicket: SnapshotTicket? {
        tickets.first { $0.group == .optimal } ?? tickets.first { $0.group == .style && $0.style == .compositeOptimal } ?? styleTickets.first
    }

    public var shadowTickets: [SnapshotTicket] {
        tickets.filter { $0.group == .shadowChallenger }
    }

    public var styleTickets: [SnapshotTicket] {
        tickets.filter { $0.group == .style || $0.group == .optimal }
    }

    public var controlTickets: [SnapshotTicket] {
        tickets.filter { $0.group == .randomControl }
    }

    public mutating func freeze(at date: Date = Date()) {
        if !isFrozen {
            isFrozen = true
            frozenAt = date
        }
        if snapshotDigest.isEmpty {
            snapshotDigest = computeDigest()
        }
    }

    public func computeDigest() -> String {
        let sortedTickets = tickets.sorted {
            if $0.group.rawValue != $1.group.rawValue {
                return $0.group.rawValue < $1.group.rawValue
            }
            let s0 = $0.style?.rawValue ?? ""
            let s1 = $1.style?.rawValue ?? ""
            if s0 != s1 { return s0 < s1 }
            let a0 = $0.shadowArm?.rawValue ?? ""
            let a1 = $1.shadowArm?.rawValue ?? ""
            if a0 != a1 { return a0 < a1 }
            return $0.rank < $1.rank
        }
        var canonical = "\(targetIssue)|\(policyVersionTag)|\(tunerVersionTag)|\(isSpecialProvisionActive)|\(randomSeed)|"
        canonical += redProbs.map { String(format: "%.6f", $0) }.joined(separator: ",")
        canonical += "|"
        canonical += blueProbs.map { String(format: "%.6f", $0) }.joined(separator: ",")
        canonical += "|"
        for t in sortedTickets {
            // 仅在存在 shadowArm 时附加，确保旧版已冻结快照的 SHA-256 摘要 100% 不变
            if let arm = t.shadowArm {
                canonical += "\(t.group.rawValue):\(t.style?.rawValue ?? "-"):\(arm.rawValue):\(t.rank):\(t.formattedString);"
            } else {
                canonical += "\(t.group.rawValue):\(t.style?.rawValue ?? "-"):\(t.rank):\(t.formattedString);"
            }
        }
        return SpecialFunctions.sha256Hex(Data(canonical.utf8))
    }

    public func verifyDigest() -> Bool {
        !snapshotDigest.isEmpty && snapshotDigest == computeDigest()
    }

    public static func makeSeed(forIssue issue: String, salt: String = "SSQQuant-v2-Control") -> UInt64 {
        SpecialFunctions.sha256UInt64("\(issue)||\(salt)")
    }

    public static func generateControlTickets(
        seed: UInt64,
        count: Int = 20,
        prevMask: UInt64,
        histExactSet: Set<UInt64>,
        poolYuan: Double,
        isSpecialProvisionActive: Bool
    ) -> [SnapshotTicket] {
        var rng = SeededRNG(seed: seed)
        let lut = MacroLUT.shared
        var out: [SnapshotTicket] = []
        out.reserveCapacity(count)

        for idx in 1...max(1, count) {
            // Fisher-Yates 无放回均匀抽取 6 枚红球
            var bag = Array(UInt8(1)...UInt8(33))
            for i in 0..<6 {
                let remaining = 33 - i
                let j = i + Int(rng.next() % UInt64(remaining))
                bag.swapAt(i, j)
            }
            let reds = Array(bag.prefix(6)).sorted()
            let blue = UInt8((rng.next() % 16) + 1)

            var mask: UInt64 = 0
            for r in reds {
                mask |= (UInt64(1) << UInt64(r - 1))
            }
            let ac = AntiCrowdingEV.evaluate(
                redsOneBased: reds,
                redMask: mask,
                blueOneBased: blue,
                prevMask: prevMask,
                histExactSet: histExactSet
            ).score
            let sScore = MacroStructure.structureScore(
                redsOneBased: reds,
                mask: mask,
                prevMask: prevMask,
                lut: lut
            )
            let ev = AntiCrowdingEV.simulateAfterTaxEV(
                antiCrowdingScore: ac,
                poolAmountYuan: poolYuan,
                isSpecialProvisionActive: isSpecialProvisionActive
            ).totalAfterTaxEV

            out.append(SnapshotTicket(
                group: .randomControl,
                style: nil,
                rank: idx,
                reds: reds,
                blue: blue,
                antiCrowdingScore: ac,
                structureScore: sScore,
                modeledPostTaxEV: ev
            ))
        }
        return out
    }

    /// 预计算精确成对中奖相关性表 rho_W(k, sameBlue, isFuyun)
    private static let exactPairwiseWinCorrTable: [Int: Double] = {
        var table: [Int: Double] = [:]
        let totalCombs = exp(SpecialFunctions.logComb(n: 33, k: 6))

        func isWin(reds: Int, blueHit: Bool, fuyun: Bool) -> Bool {
            if blueHit { return true }
            return fuyun ? (reds >= 3) : (reds >= 4)
        }

        for fuyun in [false, true] {
            let p0 = fuyun ? (2_066_488.0 / 17_721_088.0) : (1_188_988.0 / 17_721_088.0)
            let denom = p0 * (1.0 - p0)
            for sameBlue in [false, true] {
                for k in 0...6 {
                    let uCount = 6 - k
                    let remCount = 33 - (12 - k) // 21 + k
                    var pBoth = 0.0

                    for a in 0...min(k, 6) {
                        let ca = exp(SpecialFunctions.logComb(n: k, k: a))
                        for b in 0...min(uCount, 6 - a) {
                            let cb = exp(SpecialFunctions.logComb(n: uCount, k: b))
                            for c in 0...min(uCount, 6 - a - b) {
                                let d = 6 - a - b - c
                                if d < 0 || d > remCount { continue }
                                let cc = exp(SpecialFunctions.logComb(n: uCount, k: c))
                                let cd = exp(SpecialFunctions.logComb(n: remCount, k: d))
                                let pReds = (ca * cb * cc * cd) / totalCombs
                                let ri = a + b
                                let rj = a + c

                                if sameBlue {
                                    // B_i == B_j: 1/16 hit both, 15/16 miss both
                                    if isWin(reds: ri, blueHit: true, fuyun: fuyun) && isWin(reds: rj, blueHit: true, fuyun: fuyun) {
                                        pBoth += pReds * (1.0 / 16.0)
                                    }
                                    if isWin(reds: ri, blueHit: false, fuyun: fuyun) && isWin(reds: rj, blueHit: false, fuyun: fuyun) {
                                        pBoth += pReds * (15.0 / 16.0)
                                    }
                                } else {
                                    // B_i != B_j: (1,0)=1/16, (0,1)=1/16, (0,0)=14/16
                                    if isWin(reds: ri, blueHit: true, fuyun: fuyun) && isWin(reds: rj, blueHit: false, fuyun: fuyun) {
                                        pBoth += pReds * (1.0 / 16.0)
                                    }
                                    if isWin(reds: ri, blueHit: false, fuyun: fuyun) && isWin(reds: rj, blueHit: true, fuyun: fuyun) {
                                        pBoth += pReds * (1.0 / 16.0)
                                    }
                                    if isWin(reds: ri, blueHit: false, fuyun: fuyun) && isWin(reds: rj, blueHit: false, fuyun: fuyun) {
                                        pBoth += pReds * (14.0 / 16.0)
                                    }
                                }
                            }
                        }
                    }

                    let rhoW = (pBoth - p0 * p0) / denom
                    let key = (fuyun ? 100 : 0) + (sameBlue ? 10 : 0) + k
                    table[key] = rhoW
                }
            }
        }
        return table
    }()

    public static func exactPairwiseWinCorrelation(
        sharedReds k: Int,
        sameBlue: Bool,
        isSpecialProvisionActive fuyun: Bool
    ) -> Double {
        let clampedK = max(0, min(6, k))
        let key = (fuyun ? 100 : 0) + (sameBlue ? 10 : 0) + clampedK
        return exactPairwiseWinCorrTable[key] ?? 0.0
    }

    public static func computeDEFF(
        tickets: [SnapshotTicket],
        isSpecialProvisionActive: Bool
    ) -> DrawDEFFSummary {
        let m = tickets.count
        guard m > 1 else {
            return DrawDEFFSummary(
                avgSharedRed: 0,
                deffRed: 1.0,
                essRed: Double(m),
                deffWin: 1.0,
                essWin: Double(m)
            )
        }
        let masks = tickets.map(\.redMask)
        var sumK = 0.0
        var sumRhoR = 0.0
        var sumRhoW = 0.0
        let pairs = m * (m - 1) / 2

        for i in 0..<m {
            for j in (i + 1)..<m {
                let k = (masks[i] & masks[j]).nonzeroBitCount
                let sameB = tickets[i].blue == tickets[j].blue
                sumK += Double(k)
                sumRhoR += Double(11 * k - 12) / 54.0
                sumRhoW += exactPairwiseWinCorrelation(
                    sharedReds: k,
                    sameBlue: sameB,
                    isSpecialProvisionActive: isSpecialProvisionActive
                )
            }
        }

        let rhoBarR = sumRhoR / Double(pairs)
        let rhoBarW = sumRhoW / Double(pairs)
        let deffR = max(1e-6, 1.0 + Double(m - 1) * rhoBarR)
        let deffW = max(1e-6, 1.0 + Double(m - 1) * rhoBarW)

        return DrawDEFFSummary(
            avgSharedRed: sumK / Double(pairs),
            deffRed: deffR,
            essRed: Double(m) / deffR,
            deffWin: deffW,
            essWin: Double(m) / deffW
        )
    }
}
