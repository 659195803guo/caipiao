import Foundation
import SwiftUI
import UniformTypeIdentifiers
import SSQCore

public struct CloudRepoConfig: Sendable, Equatable {
    public let owner: String
    public let repo: String
    public let branch: String
    public let filePath: String

    public init(
        owner: String,
        repo: String,
        branch: String = "main",
        filePath: String = "vault/ssq_vault.json"
    ) {
        self.owner = owner.trimmingCharacters(in: .whitespacesAndNewlines)
        self.repo = repo.trimmingCharacters(in: .whitespacesAndNewlines)
        self.branch = branch.trimmingCharacters(in: .whitespacesAndNewlines)
        self.filePath = filePath.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public var isConfigured: Bool {
        !owner.isEmpty && !repo.isEmpty && !filePath.isEmpty
    }
}

public enum CloudVaultError: Error, LocalizedError, Sendable {
    case missingConfigOrToken
    case invalidEndpoint
    case httpError(Int, String)
    case malformedPayload

    public var errorDescription: String? {
        switch self {
        case .missingConfigOrToken:
            return "请先配置 GitHub 私有仓库与访问令牌 (PAT)"
        case .invalidEndpoint:
            return "私有仓库地址无效"
        case .httpError(let code, let detail):
            return "云端同步失败 (HTTP \(code))：\(detail)"
        case .malformedPayload:
            return "云端保险库 JSON 格式解析失败"
        }
    }
}

public struct CloudSyncOutcome: Sendable {
    public let merged: VaultSnapshot
    public let commitSHA: String?
    public let hadRemoteData: Bool
}

/// 轨道 1：GitHub 私有仓库 Contents API 双向无冲突加密同步；轨道 2：iCloud 云盘 / 文件导入导出文档
public actor CloudVaultService {
    private let session: URLSession

    public init(timeoutSeconds: TimeInterval = 18) {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = timeoutSeconds
        cfg.timeoutIntervalForResource = timeoutSeconds + 10
        cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
        self.session = URLSession(configuration: cfg)
    }

    public func sync(
        local: VaultSnapshot,
        config: CloudRepoConfig,
        token: String
    ) async throws -> CloudSyncOutcome {
        let trimmedToken = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard config.isConfigured, !trimmedToken.isEmpty else {
            throw CloudVaultError.missingConfigOrToken
        }

        let cleanPath = config.filePath.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let baseURLString = "https://api.github.com/repos/\(config.owner)/\(config.repo)/contents/\(cleanPath)"
        guard var components = URLComponents(string: baseURLString) else {
            throw CloudVaultError.invalidEndpoint
        }
        components.queryItems = [URLQueryItem(name: "ref", value: config.branch)]
        guard let getURL = components.url, let putURL = URL(string: baseURLString) else {
            throw CloudVaultError.invalidEndpoint
        }

        var getRequest = URLRequest(url: getURL)
        getRequest.httpMethod = "GET"
        getRequest.setValue("Bearer \(trimmedToken)", forHTTPHeaderField: "Authorization")
        getRequest.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        getRequest.setValue("SSQQuant-iOS", forHTTPHeaderField: "User-Agent")

        let (getData, getResp) = try await session.data(for: getRequest)
        let getStatus = (getResp as? HTTPURLResponse)?.statusCode ?? 0

        var remoteSnapshot: VaultSnapshot?
        var remoteSHA: String?

        if getStatus == 200 {
            let fileObj = try JSONDecoder().decode(GitHubContentResponse.self, from: getData)
            remoteSHA = fileObj.sha
            if let rawContent = fileObj.content {
                let normalizedB64 = rawContent.replacingOccurrences(of: "\n", with: "")
                if let decodedData = Data(base64Encoded: normalizedB64),
                   let remote = try? VaultSnapshot.makeDecoder().decode(VaultSnapshot.self, from: decodedData) {
                    remoteSnapshot = remote
                } else {
                    throw CloudVaultError.malformedPayload
                }
            }
        } else if getStatus != 404 {
            let msg = String(data: getData, encoding: .utf8) ?? "未知错误"
            throw CloudVaultError.httpError(getStatus, String(msg.prefix(120)))
        }

        let merged: VaultSnapshot
        if let remote = remoteSnapshot {
            merged = VaultMerger.merge(local: local, remote: remote, deviceName: local.deviceName)
        } else {
            merged = local
        }

        let encodedVault = try VaultSnapshot.makeEncoder().encode(merged)
        let b64 = encodedVault.base64EncodedString()
        let stamp = ISO8601DateFormatter().string(from: Date())
        let putBody = GitHubPutRequest(
            message: "sync(ssq): \(stamp) from \(local.deviceName)",
            content: b64,
            branch: config.branch,
            sha: remoteSHA
        )

        var putRequest = URLRequest(url: putURL)
        putRequest.httpMethod = "PUT"
        putRequest.setValue("Bearer \(trimmedToken)", forHTTPHeaderField: "Authorization")
        putRequest.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        putRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        putRequest.setValue("SSQQuant-iOS", forHTTPHeaderField: "User-Agent")
        putRequest.httpBody = try JSONEncoder().encode(putBody)

        let (putData, putResp) = try await session.data(for: putRequest)
        let putStatus = (putResp as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(putStatus) else {
            let msg = String(data: putData, encoding: .utf8) ?? "写入失败"
            throw CloudVaultError.httpError(putStatus, String(msg.prefix(120)))
        }

        let putParsed = try? JSONDecoder().decode(GitHubPutResponse.self, from: putData)
        return CloudSyncOutcome(
            merged: merged,
            commitSHA: putParsed?.commit?.sha,
            hadRemoteData: remoteSnapshot != nil
        )
    }

    private struct GitHubContentResponse: Decodable {
        let sha: String?
        let content: String?
    }

    private struct GitHubPutRequest: Encodable {
        let message: String
        let content: String
        let branch: String
        let sha: String?
    }

    private struct GitHubPutResponse: Decodable {
        struct CommitRef: Decodable { let sha: String? }
        let commit: CommitRef?
    }
}

/// 轨道 2：苹果「文件 / iCloud 云盘」零配置导入导出文档
public struct VaultJSONDocument: FileDocument {
    public static var readableContentTypes: [UTType] { [.json] }
    public var data: Data

    public init(snapshot: VaultSnapshot) {
        self.data = (try? VaultSnapshot.makeEncoder().encode(snapshot)) ?? Data("{}".utf8)
    }

    public init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }

    public func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
