import Foundation

public struct AppUpdateInfo: Sendable, Equatable {
    public let version: String
    public let buildVersion: Int
    public let releaseDate: String
    public let changelog: String
    public let downloadURL: String
    public let sourceURL: String
    public let sizeBytes: Int?
}

public enum AppUpdateError: Error, LocalizedError, Sendable {
    case invalidURL
    case badStatus(Int)
    case malformedSource

    public var errorDescription: String? {
        switch self {
        case .invalidURL: return "更新源地址无效"
        case .badStatus(let code): return "检查更新失败 (HTTP \(code))"
        case .malformedSource: return "更新源格式无法识别"
        }
    }
}

/// 应用内无线 OTA 更新服务（对接 AltStore Classic 自定义源与 `altstore://` 深度跳转协议）
public actor AppUpdateService {
    public static let defaultSourceURL = "https://github.com/659195803guo/caipiao/releases/download/latest/altstore-source.json"

    private let session: URLSession

    public init(timeoutSeconds: TimeInterval = 12) {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = timeoutSeconds
        cfg.timeoutIntervalForResource = timeoutSeconds + 6
        cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
        self.session = URLSession(configuration: cfg)
    }

    public static func currentAppVersion() -> (version: String, build: Int) {
        let ver = (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "1.2.0"
        let buildStr = (Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String) ?? "1"
        return (ver, Int(buildStr) ?? 1)
    }

    public func checkLatest(mirrorPrefix: String = "") async throws -> AppUpdateInfo? {
        let candidateURLs = Self.candidateURLStrings(for: Self.defaultSourceURL, mirrorPrefix: mirrorPrefix)
        var lastError: Error = AppUpdateError.invalidURL

        for rawURL in candidateURLs {
            guard let url = URL(string: rawURL) else { continue }
            var req = URLRequest(url: url)
            req.setValue("SSQQuant-iOS", forHTTPHeaderField: "User-Agent")
            req.setValue("application/json", forHTTPHeaderField: "Accept")
            do {
                let (data, resp) = try await session.data(for: req)
                if let http = resp as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                    lastError = AppUpdateError.badStatus(http.statusCode)
                    continue
                }
                let source = try JSONDecoder().decode(AltSourceRoot.self, from: data)
                guard let app = source.apps.first, let latest = app.versions.first else {
                    lastError = AppUpdateError.malformedSource
                    continue
                }
                let remoteBuild = Int(latest.buildVersion ?? "0") ?? 0
                let current = Self.currentAppVersion()
                let isNewer = Self.isRemoteNewer(
                    remoteVersion: latest.version,
                    remoteBuild: remoteBuild,
                    currentVersion: current.version,
                    currentBuild: current.build
                )
                guard isNewer else { return nil }
                return AppUpdateInfo(
                    version: latest.version,
                    buildVersion: remoteBuild,
                    releaseDate: latest.date ?? "",
                    changelog: latest.localizedDescription ?? "包含新功能与算法升级",
                    downloadURL: latest.downloadURL,
                    sourceURL: source.sourceURL ?? Self.defaultSourceURL,
                    sizeBytes: latest.size
                )
            } catch {
                lastError = error
            }
        }
        throw lastError
    }

    public static func altStoreInstallURL(for downloadURL: String, mirrorPrefix: String = "") -> URL? {
        let finalTarget = applyMirror(mirrorPrefix, to: downloadURL)
        var cs = CharacterSet.urlQueryAllowed
        cs.remove(charactersIn: "&=?+")
        guard let encoded = finalTarget.addingPercentEncoding(withAllowedCharacters: cs) else { return nil }
        return URL(string: "altstore://install?url=\(encoded)")
    }

    public static func altStoreSourceURL(mirrorPrefix: String = "") -> URL? {
        let finalSource = applyMirror(mirrorPrefix, to: defaultSourceURL)
        var cs = CharacterSet.urlQueryAllowed
        cs.remove(charactersIn: "&=?+")
        guard let encoded = finalSource.addingPercentEncoding(withAllowedCharacters: cs) else { return nil }
        return URL(string: "altstore://source?url=\(encoded)")
    }

    private static func candidateURLStrings(for target: String, mirrorPrefix: String) -> [String] {
        let mirrored = applyMirror(mirrorPrefix, to: target)
        if mirrored != target {
            return [mirrored, target]
        }
        return [target]
    }

    private static func applyMirror(_ prefix: String, to target: String) -> String {
        let clean = prefix.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.hasPrefix("https://") else { return target }
        return clean.hasSuffix("/") ? clean + target : clean + "/" + target
    }

    private static func isRemoteNewer(
        remoteVersion: String,
        remoteBuild: Int,
        currentVersion: String,
        currentBuild: Int
    ) -> Bool {
        let rv = remoteVersion.split(separator: ".").compactMap { Int($0) }
        let cv = currentVersion.split(separator: ".").compactMap { Int($0) }
        let count = max(rv.count, cv.count)
        for i in 0..<count {
            let a = i < rv.count ? rv[i] : 0
            let b = i < cv.count ? cv[i] : 0
            if a != b { return a > b }
        }
        return remoteBuild > currentBuild
    }

    private struct AltSourceRoot: Decodable {
        let sourceURL: String?
        let apps: [AltApp]
    }

    private struct AltApp: Decodable {
        let versions: [AltVersion]
    }

    private struct AltVersion: Decodable {
        let version: String
        let buildVersion: String?
        let date: String?
        let localizedDescription: String?
        let downloadURL: String
        let size: Int?
    }
}
