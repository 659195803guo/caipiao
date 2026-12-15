import Foundation

/// 多格式双色球历史开奖数据解析器（兼容 500.com HTML、中彩网 JSON、标准 JSON、TXT/CSV）
public enum HistoryParser {
    public static func decodeData(_ data: Data) -> String {
        if let utf8 = String(data: data, encoding: .utf8),
           utf8.contains("tdata") || utf8.contains("t_tr") || utf8.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix("{") || utf8.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix("[") {
            return utf8
        }
        let gbkEncoding = String.Encoding(
            rawValue: CFStringConvertEncodingToNSStringEncoding(
                CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)
            )
        )
        if let gbk = String(data: data, encoding: gbkEncoding), !gbk.isEmpty {
            return gbk
        }
        return String(decoding: data, as: UTF8.self)
    }

    /// 自动探测并解析任意受支持文本/HTML/JSON
    public static func parseAny(_ rawText: String) -> [DrawRecord] {
        let trimmed = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        if trimmed.hasPrefix("{") || trimmed.hasPrefix("[") {
            let jsonDraws = parseJSON(trimmed)
            if !jsonDraws.isEmpty { return jsonDraws }
        }

        if trimmed.localizedCaseInsensitiveContains("<tr") {
            let htmlDraws = parse500ComHTML(trimmed)
            if !htmlDraws.isEmpty { return htmlDraws }
        }

        return parseDelimitedText(trimmed)
    }

    /// 移植并增强 500.com HTML 表格解析（处理嵌套表格、HTML 注释列错位、5/7 位期号与奖池提取）
    public static func parse500ComHTML(_ html: String) -> [DrawRecord] {
        let chunks = html.components(separatedBy: "<tr")
        guard chunks.count > 1 else { return [] }

        let cellRegex = try? NSRegularExpression(pattern: "<t[dh][^>]*>([\\s\\S]*?)</t[dh]>", options: [.caseInsensitive])
        let commentRegex = try? NSRegularExpression(pattern: "<!--[\\s\\S]*?-->", options: [])
        let tagRegex = try? NSRegularExpression(pattern: "<[^>]+>", options: [])
        let dateRegex = try? NSRegularExpression(pattern: "\\d{4}-\\d{2}-\\d{2}", options: [])

        var draws: [DrawRecord] = []
        for idx in 1..<chunks.count {
            var rowHtml = chunks[idx].components(separatedBy: "</tr>")[0]
            if let cr = commentRegex {
                rowHtml = cr.stringByReplacingMatches(
                    in: rowHtml,
                    range: NSRange(rowHtml.startIndex..., in: rowHtml),
                    withTemplate: ""
                )
            }
            guard !rowHtml.isEmpty, let cellRegex else { continue }

            let nsRow = rowHtml as NSString
            let matches = cellRegex.matches(in: rowHtml, range: NSRange(location: 0, length: nsRow.length))
            if matches.count < 9 { continue }

            var cells: [String] = []
            cells.reserveCapacity(matches.count)
            for m in matches {
                var inner = nsRow.substring(with: m.range(at: 1))
                if let tr = tagRegex {
                    inner = tr.stringByReplacingMatches(
                        in: inner,
                        range: NSRange(inner.startIndex..., in: inner),
                        withTemplate: ""
                    )
                }
                inner = inner.replacingOccurrences(of: "&nbsp;", with: " ")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                cells.append(inner)
            }

            let issueDigits = cells[0].filter(\.isNumber)
            guard issueDigits.count == 5 || issueDigits.count == 7 else { continue }
            let issue = DrawRecord.normalizeIssue(issueDigits)

            let reds = cells[1...6].compactMap { UInt8($0.filter(\.isNumber)) }.sorted()
            guard let blue = UInt8(cells[7].filter(\.isNumber)) else { continue }
            guard reds.count == 6, Set(reds).count == 6, reds.allSatisfy({ $0 >= 1 && $0 <= 33 }), (1...16).contains(blue) else {
                continue
            }

            var drawDate = ""
            var dateIdx = -1
            for i in stride(from: cells.count - 1, through: 8, by: -1) {
                if let dr = dateRegex,
                   let dm = dr.firstMatch(in: cells[i], range: NSRange(cells[i].startIndex..., in: cells[i])) {
                    drawDate = (cells[i] as NSString).substring(with: dm.range)
                    dateIdx = i
                    break
                }
            }

            var poolAmount: Double?
            for i in 8..<cells.count where i != dateIdx {
                let digits = cells[i].filter(\.isNumber)
                if digits.count >= 6, let parsed = parsePoolAmount(cells[i]), parsed > 1_000_000 {
                    poolAmount = parsed
                    break
                }
            }

            draws.append(DrawRecord(issue: issue, date: drawDate, reds: reds, blue: blue, poolAmount: poolAmount))
        }
        return DrawRecord.applyHysteresisStates(to: draws, descending: true)
    }

    public static func parseJSON(_ rawText: String) -> [DrawRecord] {
        guard let data = rawText.data(using: .utf8) else { return [] }
        let decoder = JSONDecoder()

        if let seed = try? decoder.decode(SeedPayload.self, from: data), !seed.data.isEmpty {
            return DrawRecord.applyHysteresisStates(to: seed.data, descending: true)
        }
        if let directArray = try? decoder.decode([DrawRecord].self, from: data), !directArray.isEmpty {
            return DrawRecord.applyHysteresisStates(to: directArray, descending: true)
        }

        // 兼容福彩官网 CWL JSON 或简化 JSON 对象
        guard let jsonObj = try? JSONSerialization.jsonObject(with: data) else { return [] }
        let arrayAny: [[String: Any]]
        if let arr = jsonObj as? [[String: Any]] {
            arrayAny = arr
        } else if let dict = jsonObj as? [String: Any] {
            arrayAny = (dict["data"] as? [[String: Any]]) ?? (dict["result"] as? [[String: Any]]) ?? []
        } else {
            return []
        }

        var draws: [DrawRecord] = []
        for item in arrayAny {
            let issueRaw = String(describing: item["issue"] ?? item["code"] ?? item["expect"] ?? "")
            let issue = DrawRecord.normalizeIssue(issueRaw)
            let date = String(describing: item["date"] ?? item["opendate"] ?? "").prefix(10)

            var reds: [UInt8] = []
            if let arr = item["reds"] as? [Int] {
                reds = arr.compactMap { UInt8(exactly: $0) }
            } else if let redStr = item["red"] as? String {
                reds = redStr.split { $0 == "," || $0 == " " }.compactMap { UInt8($0) }
            }

            var blue: UInt8 = 0
            if let bInt = item["blue"] as? Int, let b = UInt8(exactly: bInt) {
                blue = b
            } else if let bStr = item["blue"] as? String, let b = UInt8(bStr.trimmingCharacters(in: .whitespaces)) {
                blue = b
            }

            let pool: Double?
            if let pNum = item["poolAmount"] as? Double {
                pool = pNum
            } else if let pStr = item["poolmoney"] as? String {
                pool = parsePoolAmount(pStr)
            } else {
                pool = nil
            }

            let active = (item["isSpecialProvisionActive"] as? Bool) ?? false
            let rec = DrawRecord(
                issue: issue,
                date: String(date),
                reds: reds.sorted(),
                blue: blue,
                poolAmount: pool,
                isSpecialProvisionActive: active
            )
            if rec.isValid {
                draws.append(rec)
            }
        }
        return DrawRecord.applyHysteresisStates(to: draws, descending: true)
    }

    public static func parseDelimitedText(_ rawText: String) -> [DrawRecord] {
        var draws: [DrawRecord] = []
        let lines = rawText.components(separatedBy: .newlines)
        for line in lines {
            let clean = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if clean.isEmpty { continue }
            let parts = clean.split { ",;\t ".contains($0) }.map(String.init)
            if parts.count < 8 { continue }

            var issue = ""
            var date = ""
            var reds: [UInt8] = []
            var blue: UInt8 = 0

            if parts.count >= 10,
               parts[1].range(of: "^\\d{4}-\\d{2}-\\d{2}$", options: .regularExpression) != nil,
               parts[2].range(of: "^\\d{5,8}$", options: .regularExpression) != nil {
                date = parts[1]
                issue = DrawRecord.normalizeIssue(parts[2])
                reds = parts[3...8].compactMap { UInt8($0) }
                blue = UInt8(parts[9]) ?? 0
            } else {
                issue = DrawRecord.normalizeIssue(parts[0])
                reds = parts[1...6].compactMap { UInt8($0) }
                blue = UInt8(parts[7]) ?? 0
                if let range = clean.range(of: "\\d{4}-\\d{2}-\\d{2}", options: .regularExpression) {
                    date = String(clean[range])
                }
            }

            let rec = DrawRecord(issue: issue, date: date, reds: reds.sorted(), blue: blue)
            if rec.isValid {
                draws.append(rec)
            }
        }
        return DrawRecord.applyHysteresisStates(to: draws, descending: true)
    }

    public static func parsePoolAmount(_ text: String) -> Double? {
        let stripped = text.replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: "元", with: "")
            .replacingOccurrences(of: "￥", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let range = stripped.range(of: "\\d+(?:\\.\\d+)?", options: .regularExpression),
              var val = Double(stripped[range]) else {
            return nil
        }
        if text.contains("亿") { val *= 1e8 }
        else if text.contains("万") { val *= 1e4 }
        return val
    }
}
