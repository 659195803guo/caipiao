import Foundation
import Testing
@testable import SSQCore

@Suite("MacroStructure & Bitmask Exactness Tests")
struct MacroAndBitmaskTests {
    @Test("Exact enumeration of all C(33,6) = 1,107,568 combinations")
    func exactTotalCombinations() {
        let lut = MacroLUT.shared
        #expect(lut.totalCombinations == 1_107_568)
        #expect(abs(lut.probSum[102] - lut.probSum.max()!) < 1e-12)
        #expect(abs(lut.nlpSum[102] - 0.0) < 1e-12)
        #expect(abs(lut.probAC[8] - 0.3066) < 0.002)
    }

    @Test("Branchless UInt64 bitmask metrics match naive loops 100% across 2,000 random combinations")
    func branchlessBitmaskMatchesNaive() {
        var rng = SeededRNG(seed: 998877)
        let prevMask = DrawRecord(issue: "prev", date: "", reds: [2, 5, 11, 17, 25, 31], blue: 4).redMask

        for _ in 0..<2000 {
            var pool = Array(UInt8(1)...UInt8(33))
            for i in 0..<6 {
                let j = i + Int(rng.next() % UInt64(33 - i))
                pool.swapAt(i, j)
            }
            let reds = pool[0..<6].sorted()
            let mask = DrawRecord(issue: "t", date: "", reds: reds, blue: 1).redMask
            let m = MacroStructure.extractMetrics(redsOneBased: reds, mask: mask, prevMask: prevMask)

            // Naive verification
            let naiveSum = reds.reduce(0) { $0 + Int($1) }
            let naiveSpan = Int(reds[5] - reds[0])
            let naiveOdd = reds.filter { $0 % 2 == 1 }.count
            let naiveBig = reds.filter { $0 >= 17 }.count
            let naiveZ1 = reds.filter { $0 <= 11 }.count
            let naiveZ2 = reds.filter { $0 >= 12 && $0 <= 22 }.count
            let naiveZ3 = reds.filter { $0 >= 23 }.count
            let lotteryPrimes: Set<UInt8> = [1, 2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31]
            let naivePrime = reds.filter { lotteryPrimes.contains($0) }.count

            var diffs = Set<UInt8>()
            for i in 0..<6 {
                for j in (i + 1)..<6 {
                    diffs.insert(reds[j] - reds[i])
                }
            }
            let naiveAC = diffs.count - 5
            let naiveTails = Set(reds.map { $0 % 10 }).count

            var naiveGroups = 0
            var naivePairs = 0
            var inGroup = false
            for i in 1..<6 {
                if reds[i] == reds[i - 1] + 1 {
                    naivePairs += 1
                    if !inGroup {
                        naiveGroups += 1
                        inGroup = true
                    }
                } else {
                    inGroup = false
                }
            }

            #expect(m.sum == naiveSum)
            #expect(m.span == naiveSpan)
            #expect(m.oddCount == naiveOdd)
            #expect(m.bigCount == naiveBig)
            #expect(m.zone1 == naiveZ1 && m.zone2 == naiveZ2 && m.zone3 == naiveZ3)
            #expect(m.primeLotteryCount == naivePrime)
            #expect(m.ac == naiveAC)
            #expect(m.distinctTails == naiveTails)
            #expect(m.consecPairs == naivePairs)
            #expect(m.consecGroups == naiveGroups)
        }
    }

    @Test("PrimeConvention strictly separates 12-prime lottery vs 11-prime math convention")
    func primeConventionIsolation() {
        let maskOnlyOne = UInt64(1) << 0 // ball 01
        #expect((maskOnlyOne & PrimeConvention.lotteryIncludeOne.bitmask) != 0)
        #expect((maskOnlyOne & PrimeConvention.mathematical.bitmask) == 0)
        #expect(PrimeConvention.lotteryIncludeOne.bitmask.nonzeroBitCount == 12)
        #expect(PrimeConvention.mathematical.bitmask.nonzeroBitCount == 11)
    }
}
