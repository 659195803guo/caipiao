import Foundation

public struct OCRTicketCandidate: Codable, Sendable, Equatable, Identifiable {
    public let id: UUID
    public var reds: [UInt8]
    public var blue: UInt8
    public var multiplier: Int
    public let rawLine: String
    public let confidenceNote: String

    public init(
        id: UUID = UUID(),
        reds: [UInt8],
        blue: UInt8,
        multiplier: Int = 1,
        rawLine: String,
        confidenceNote: String = "识别成功"
    ) {
        self.id = id
        self.reds = reds.sorted()
        self.blue = blue
        self.multiplier = max(1, min(99, multiplier))
        self.rawLine = rawLine
        self.confidenceNote = confidenceNote
    }

    public var formattedString: String {
        let rStr = reds.map { String(format: "%02d", $0) }.joined(separator: " ")
        return "\(rStr) + \(String(format: "%02d", blue))"
    }
}

public struct OCRParseResult: Codable, Sendable, Equatable {
    public let targetIssue: String?
    public let multiplier: Int?
    public let entries: [OCRTicketCandidate]

    public init(
        targetIssue: String?,
        multiplier: Int?,
        entries: [OCRTicketCandidate]
    ) {
        self.targetIssue = targetIssue
        self.multiplier = multiplier
        self.entries = entries
    }
}

/// 纸质双色球彩票 OCR 文本行纯 Swift 解析器（支持单票多注、期号、倍数）
public enum TicketOCRParser {
    public static func parse(lines: [String]) -> OCRParseResult {
        var detectedIssue: String?
        var detectedMult: Int?
        var entries: [OCRTicketCandidate] = []
        var seenTickets = Set<String>()

        for raw in lines {
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty { continue }

            if detectedIssue == nil, let issue = extractIssue(from: trimmed) {
                detectedIssue = issue
            }
            if detectedMult == nil, let mult = extractMultiplier(from: trimmed) {
                detectedMult = mult
            }

            if let candidate = extractTicketLine(from: trimmed) {
                let key = candidate.formattedString
                if !seenTickets.contains(key) {
                    seenTickets.insert(key)
                    entries.append(candidate)
                }
            }
        }

        let finalMult = detectedMult ?? 1
        let normalizedEntries = entries.map { entry in
            OCRTicketCandidate(
                id: entry.id,
                reds: entry.reds,
                blue: entry.blue,
                multiplier: entry.multiplier > 1 ? entry.multiplier : finalMult,
                rawLine: entry.rawLine,
                confidenceNote: entry.confidenceNote
            )
        }

        return OCRParseResult(
            targetIssue: detectedIssue,
            multiplier: detectedMult,
            entries: normalizedEntries
        )
    }

    private static func extractIssue(from line: String) -> String? {
        // 匹配 "第2026144期" / "期号:2026144" / 独立 7 位 202xxxx
        let patterns = [
            #"(?:期号|第)\s*[:：]?\s*(20\d{5})"#,
            #"\b(20\d{5})\b"#
        ]
        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern),
               let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
               let range = Range(match.range(at: 1), in: line) {
                return String(line[range])
            }
        }
        return nil
    }

    private static func extractMultiplier(from line: String) -> Int? {
        // 匹配 "1倍" / "倍数:2" / "x3"
        let patterns = [
            #"(\d{1,2})\s*倍"#,
            #"倍数\s*[:：]?\s*(\d{1,2})"#
        ]
        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern),
               let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
               let range = Range(match.range(at: 1), in: line),
               let val = Int(line[range]), val >= 1, val <= 99 {
                return val
            }
        }
        return nil
    }

    private static func extractTicketLine(from line: String) -> OCRTicketCandidate? {
        // 过滤明显属于日期/金额/站点号/流水号的行（包含年-月-日、元、站号、流水、销售时间等）
        let ignoreKeywords = ["销售", "开奖时间", "元", "地址", "站号", "流水", "校验", "电话", "金额"]
        if ignoreKeywords.contains(where: { line.contains($0) }) {
            // 若行里同时带 + 号和数字，仍尝试按分隔符解析
            if !line.contains("+") && !line.contains("蓝") {
                return nil
            }
        }

        let lineMult = extractMultiplier(from: line) ?? 1

        // 1. 若有明确分隔符（+ / - / : / 蓝），优先分红蓝段提取
        let normalized = line
            .replacingOccurrences(of: "：", with: ":")
            .replacingOccurrences(of: "—", with: "-")
            .replacingOccurrences(of: "＋", with: "+")

        if let splitRange = normalized.range(of: #"(?:\+|蓝\s*:?|-|:)"#, options: .regularExpression) {
            let leftPart = String(normalized[..<splitRange.lowerBound])
            let rightPart = String(normalized[splitRange.upperBound...])
            let leftNums = extractTwoDigitOrSmallInts(from: leftPart)
            let rightNums = extractTwoDigitOrSmallInts(from: rightPart)

            if leftNums.count >= 6, let blueCandidate = rightNums.first {
                let reds = Array(leftNums.suffix(6))
                if isValidTicket(reds: reds, blue: blueCandidate) {
                    return OCRTicketCandidate(
                        reds: reds.map { UInt8($0) },
                        blue: UInt8(blueCandidate),
                        multiplier: lineMult,
                        rawLine: line,
                        confidenceNote: "分隔符精确匹配"
                    )
                }
            }
        }

        // 2. 无明确分隔符：剔除行首序号（如 ① / 1. / A. / A)），若恰好得到 7 个有效两位数且前6个互异1..33、第7个1..16
        var cleaned = normalized.replacingOccurrences(
            of: #"^\s*(?:[①②③④⑤⑥⑦⑧⑨⑩]|\d+[.)、]|[A-Za-z][.)：:]?)\s*"#,
            with: "",
            options: .regularExpression
        )
        // 去掉末尾倍数标注以免干扰数字提取
        cleaned = cleaned.replacingOccurrences(
            of: #"\(\s*\d{1,2}\s*倍\s*\)|\d{1,2}\s*倍"#,
            with: "",
            options: .regularExpression
        )

        let nums = extractTwoDigitOrSmallInts(from: cleaned)
        if nums.count == 7 {
            let reds = Array(nums.prefix(6))
            let blue = nums[6]
            if isValidTicket(reds: reds, blue: blue) {
                return OCRTicketCandidate(
                    reds: reds.map { UInt8($0) },
                    blue: UInt8(blue),
                    multiplier: lineMult,
                    rawLine: line,
                    confidenceNote: "7 码顺序匹配"
                )
            }
        }

        return nil
    }

    private static func extractTwoDigitOrSmallInts(from text: String) -> [Int] {
        // 仅提取 1...2 位的独立数字（避免把 2026144 期号当球号）
        guard let regex = try? NSRegularExpression(pattern: #"(?<!\d)\d{1,2}(?!\d)"#) else {
            return []
        }
        let matches = regex.matches(in: text, range: NSRange(text.startIndex..., in: text))
        return matches.compactMap { m -> Int? in
            guard let range = Range(m.range, in: text) else { return nil }
            return Int(text[range])
        }
    }

    private static func isValidTicket(reds: [Int], blue: Int) -> Bool {
        guard reds.count == 6, blue >= 1, blue <= 16 else { return false }
        let uniqueReds = Set(reds)
        guard uniqueReds.count == 6 else { return false }
        return uniqueReds.allSatisfy { $0 >= 1 && $0 <= 33 }
    }
}
