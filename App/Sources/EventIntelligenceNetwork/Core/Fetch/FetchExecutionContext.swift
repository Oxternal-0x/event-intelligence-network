import Foundation

public struct FetchExecutionContext: Sendable {
    public let credentialVault: (any CredentialVault)?
    public let traceID: String
    public let isUserInitiated: Bool
    public let userApprovedCredentialAccess: Bool
    public let now: @Sendable () -> Date
    public let delay: @Sendable (TimeInterval) async -> Void

    public init(
        credentialVault: (any CredentialVault)? = nil,
        traceID: String = UUID().uuidString,
        isUserInitiated: Bool = false,
        userApprovedCredentialAccess: Bool = false,
        now: @escaping @Sendable () -> Date = { Date() },
        delay: @escaping @Sendable (TimeInterval) async -> Void = FetchExecutionContext.defaultDelay
    ) {
        self.credentialVault = credentialVault
        self.traceID = traceID
        self.isUserInitiated = isUserInitiated
        self.userApprovedCredentialAccess = userApprovedCredentialAccess
        self.now = now
        self.delay = delay
    }

    public static func defaultDelay(_ seconds: TimeInterval) async {
        guard seconds > 0 else {
            return
        }

        let cappedSeconds = min(seconds, Double(UInt64.max) / 1_000_000_000)
        try? await Task.sleep(nanoseconds: UInt64(cappedSeconds * 1_000_000_000))
    }
}
