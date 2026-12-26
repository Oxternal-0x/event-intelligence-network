import Foundation

public enum RequestSigningMode: Codable, Hashable, Sendable {
    case none
    case apiKeyHeader(name: String)
    case bearerTokenHeader(name: String)
    case queryParameter(name: String)
    case unsupported(reason: String)

    public static func defaultMode(for policy: CredentialPolicy) -> RequestSigningMode {
        switch policy.requirement {
        case .none:
            return .none
        case .apiKeyRequired:
            return .apiKeyHeader(name: "x-api-key")
        case .bearerTokenRequired, .oauthRequired, .userSessionRequired:
            return .bearerTokenHeader(name: "Authorization")
        case .walletPrivateKeyRequired:
            return .unsupported(reason: "Wallet request signing is not supported by the shared fetch executor yet.")
        case .usernamePasswordRequired:
            return .unsupported(reason: "Username/password request signing is not supported by the shared fetch executor.")
        case .unsupported:
            return .unsupported(reason: policy.unsupportedReason ?? "Credential policy is unsupported.")
        }
    }
}

public protocol RequestSigner: Sendable {
    func sign(
        _ request: HTTPRequest,
        credential: ResolvedSecret?,
        mode: RequestSigningMode,
        sourceID: String
    ) throws -> HTTPRequest
}

public struct DefaultRequestSigner: RequestSigner {
    public init() {}

    public func sign(
        _ request: HTTPRequest,
        credential: ResolvedSecret?,
        mode: RequestSigningMode,
        sourceID: String
    ) throws -> HTTPRequest {
        switch mode {
        case .none:
            return request
        case .unsupported(let reason):
            throw FetchError.unsupported(sourceID: sourceID, reason: reason)
        case .apiKeyHeader(let name):
            let value = try requiredSecretValue(credential, sourceID: sourceID)
            return request.addingHeader(name: name, value: value)
        case .bearerTokenHeader(let name):
            let value = try requiredSecretValue(credential, sourceID: sourceID)
            return request.addingHeader(name: name, value: "Bearer \(value)")
        case .queryParameter(let name):
            let value = try requiredSecretValue(credential, sourceID: sourceID)
            return request.addingQueryParameter(name: name, value: value)
        }
    }

    private func requiredSecretValue(
        _ credential: ResolvedSecret?,
        sourceID: String
    ) throws -> String {
        guard let credential else {
            throw FetchError.signingFailed(
                sourceID: sourceID,
                reason: "Required credential was not resolved."
            )
        }

        let value = credential.withSecret { $0 }
        guard !value.isEmpty else {
            throw FetchError.signingFailed(
                sourceID: sourceID,
                reason: "Resolved credential is empty."
            )
        }

        return value
    }
}
