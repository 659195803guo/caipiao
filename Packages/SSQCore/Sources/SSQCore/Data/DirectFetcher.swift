import Foundation

public enum FetchSourceKind: String, Codable, Sendable, CaseIterable {
    case direct500 = "500.com 国内直连"
    case directCWL = "福彩官网容灾备源"
    case customMirror = "自定义国内静态镜像"
}

public struct FetchSyncResult: Sendable, Equatable {
    public let draws: [DrawRecord]
    public let sourceUsed: FetchSourceKind
    public let rawCount: Int
}

public enum DirectFetchError: Error, LocalizedError, Sendable {
    case allSourcesFailed(String)
    case emptyRecords

    public var errorDescription: String? {
        switch self {
        case .allSourcesFailed(let msg): return "所有国内数据源同步失败：\(msg)"
        case .emptyRecords: return "未解析到有效开奖记录"
        }
    }
}

/// 端侧国内免代理直连抓取器（URLSession 无 CORS 限制，支持主/备/静态镜像三级容灾）
public actor DirectFetcher {
    public static let default500RecentURL = "https://datachart.500.com/ssq/history/newinc/history.php?start=03001&end=99999"
    public static let defaultCWLURL = "https://www.cwl.gov.cn/cwl_admin/front/cwlkj/search/kjxx/findDrawNotice?name=ssq&issueCount=100&issueStart=&issueEnd=&dayStart=&dayEnd="

    private let session: URLSession

    public init(timeoutSeconds: TimeInterval = 20) {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = timeoutSeconds
        config.timeoutIntervalForResource = timeoutSeconds + 10
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        self.session = URLSession(configuration: config)
    }

    public func syncLatest(
        preferredSource: FetchSourceKind = .direct500,
        mirrorURLString: String? = nil
    ) async throws -> FetchSyncResult {
        var order: [FetchSourceKind] = [preferredSource]
        for candidate in FetchSourceKind.allCases where candidate != preferredSource {
            if candidate == .customMirror && (mirrorURLString ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                continue
            }
            order.append(candidate)
        }

        var errors: [String] = []
        for source in order {
            do {
                let draws = try await fetchFromSource(source, mirrorURLString: mirrorURLString)
                if !draws.isEmpty {
                    return FetchSyncResult(draws: draws, sourceUsed: source, rawCount: draws.count)
                }
            } catch {
                errors.append("\(source.rawValue): \(error.localizedDescription)")
            }
        }
        throw DirectFetchError.allSourcesFailed(errors.joined(separator: " | "))
    }

    private func fetchFromSource(_ source: FetchSourceKind, mirrorURLString: String?) async throws -> [DrawRecord] {
        let urlString: String
        let referer: String
        switch source {
        case .direct500:
            urlString = Self.default500RecentURL
            referer = "https://datachart.500.com/ssq/history/history.shtml"
        case .directCWL:
            urlString = Self.defaultCWLURL
            referer = "https://www.cwl.gov.cn/"
        case .customMirror:
            guard let custom = mirrorURLString?.trimmingCharacters(in: .whitespacesAndNewlines),
                  custom.hasPrefix("https://") else {
                throw DirectFetchError.emptyRecords
            }
            urlString = custom
            referer = custom
        }

        guard let url = URL(string: urlString) else {
            throw DirectFetchError.emptyRecords
        }
        var request = URLRequest(url: url)
        request.setValue(
            "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1",
            forHTTPHeaderField: "User-Agent"
        )
        request.setValue(referer, forHTTPHeaderField: "Referer")
        request.setValue("zh-CN,zh;q=0.9", forHTTPHeaderField: "Accept-Language")

        let (data, response) = try await session.data(for: request)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw NSError(domain: "SSQDirectFetcher", code: http.statusCode, userInfo: [
                NSLocalizedDescriptionKey: "HTTP \(http.statusCode)"
            ])
        }
        let text = HistoryParser.decodeData(data)
        let parsed = HistoryParser.parseAny(text)
        guard !parsed.isEmpty else {
            throw DirectFetchError.emptyRecords
        }
        return parsed
    }
}
