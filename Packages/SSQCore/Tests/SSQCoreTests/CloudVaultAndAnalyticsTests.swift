import Foundation
import Testing
@testable import SSQCore

@Suite("CloudVault & PurchaseAnalytics Tests")
struct CloudVaultAndAnalyticsTests {
    @Test("SavedTicket backward-compatible legacy JSON decoding")
    func legacyTicketDecoding() throws {
        let legacyJSON = """
        {
          "id": "11111111-2222-3333-4444-555555555555",
          "createdAt": 0,
          "targetIssue": "2026144",
          "reds": [4, 11, 16, 24, 29, 33],
          "blue": 7,
          "multiplier": 2,
          "style": "compositeOptimal",
          "isPurchased": true,
          "note": "legacy"
        }
        """
        let data = try #require(legacyJSON.data(using: .utf8))
        let ticket = try JSONDecoder().decode(SavedTicket.self, from: data)
        #expect(ticket.multiplier == 2)
        #expect(ticket.isPurchased == true)
        #expect(ticket.source == .recommended)
        #expect(ticket.isDeleted == false)
        #expect(ticket.updatedAt == ticket.createdAt)
    }

    @Test("VaultMerger deterministic merge & soft-delete tombstone preservation")
    func vaultMergeAndTombstone() {
        let t1ID = UUID()
        let t2ID = UUID()
        let t0 = Date(timeIntervalSince1970: 1_000_000)
        let t1 = Date(timeIntervalSince1970: 1_000_500)

        let localTicket1 = SavedTicket(
            id: t1ID,
            createdAt: t0,
            updatedAt: t1,
            targetIssue: "2026144",
            reds: [4, 11, 16, 24, 29, 33],
            blue: 7,
            multiplier: 3,
            isPurchased: true,
            isDeleted: true
        )
        let remoteTicket1 = SavedTicket(
            id: t1ID,
            createdAt: t0,
            updatedAt: t0,
            targetIssue: "2026144",
            reds: [4, 11, 16, 24, 29, 33],
            blue: 7,
            multiplier: 1,
            isPurchased: true,
            isDeleted: false
        )
        let remoteTicket2 = SavedTicket(
            id: t2ID,
            createdAt: t1,
            updatedAt: t1,
            targetIssue: "2026144",
            reds: [1, 2, 3, 4, 5, 6],
            blue: 8,
            isPurchased: true
        )

        let localVault = VaultSnapshot(updatedAt: t1, deviceName: "iPhone", tickets: [localTicket1])
        let remoteVault = VaultSnapshot(updatedAt: t0, deviceName: "Mac", tickets: [remoteTicket1, remoteTicket2])
        let merged = VaultMerger.merge(local: localVault, remote: remoteVault)

        #expect(merged.tickets.count == 2)
        let m1 = merged.tickets.first { $0.id == t1ID }
        #expect(m1?.isDeleted == true)
        #expect(m1?.multiplier == 3)
        let ledger = PrizeEvaluator.computeLedger(tickets: merged.tickets, budgetConfig: merged.budgetConfig)
        #expect(ledger.totalPurchasedBets == 1)
    }

    @Test("MultiplierTaxAdvisor 3x tax-free vs 4x tax cliff warning")
    func multiplierTaxCliff() {
        let a3 = MultiplierTaxAdvisor.evaluate(multiplier: 3)
        #expect(a3.thirdPrizeTaxTriggered == false)
        #expect(a3.thirdPrizeNet == 9_000.0)
        #expect(a3.warningMessage == nil)

        let a4 = MultiplierTaxAdvisor.evaluate(multiplier: 4)
        #expect(a4.thirdPrizeTaxTriggered == true)
        #expect(a4.thirdPrizeGross == 12_000.0)
        #expect(a4.thirdPrizeNet == 9_600.0)
        #expect(a4.warningMessage != nil)
    }

    @Test("PurchaseAnalytics attribution, probability baseline & birthday bias")
    func purchaseAnalyticsAndBias() {
        let d1 = DrawRecord(issue: "2026143", date: "2026-12-13", reds: [7, 15, 17, 21, 27, 30], blue: 14, poolAmount: 1_264_834_671)
        let tBirthday = SavedTicket(
            targetIssue: "2026143",
            reds: [2, 6, 8, 15, 18, 28],
            blue: 14,
            multiplier: 2,
            source: .manual,
            policyVersionTag: "v1.0",
            isPurchased: true
        )
        let tDeleted = SavedTicket(
            targetIssue: "2026143",
            reds: [1, 2, 3, 4, 5, 6],
            blue: 1,
            multiplier: 5,
            isPurchased: true,
            isDeleted: true
        )

        let report = PurchaseAnalytics.analyze(tickets: [tBirthday, tDeleted], draws: [d1])
        #expect(report.totalPurchasedTickets == 1)
        #expect(report.totalPurchasedBets == 2)
        #expect(report.verifiedPurchasedTickets == 1)
        #expect(report.avgRedHits == 1.0)
        #expect(report.blueHitRate == 1.0)
        #expect(report.totalNetWon == 10.0) // 0~2 red + 1 blue (or 1+1 = 6th prize ¥5 x 2)
        #expect(report.personalBias.allBirthdayTicketRatio == 1.0)
    }
}
