import Foundation

public protocol ExternalSourceAdapter: Sendable {
    var metadata: SourceMetadata { get }
    var requestPolicy: RequestPolicy { get }
    var rateLimitPolicy: RateLimitPolicy { get }
    var credentialPolicy: CredentialPolicy { get }

    func fetch(_ request: SourceRequest) async throws -> SourceFetchResult
    func healthStatus() async -> SourceHealthStatus
}
