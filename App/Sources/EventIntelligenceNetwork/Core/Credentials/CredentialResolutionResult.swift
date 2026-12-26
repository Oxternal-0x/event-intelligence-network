import Foundation

public enum CredentialResolutionStatus: String, Codable, Hashable, Sendable {
    case resolved
    case missing
    case unauthorized
    case expired
    case unsupported
    case denied
    case failed
}

public struct ResolvedSecret: Hashable, Sendable {
    private let value: String

    public init(unsafeValue: String) {
        self.value = unsafeValue
    }

    public var isEmpty: Bool {
        value.isEmpty
    }

    public func withSecret<T>(_ body: (String) throws -> T) rethrows -> T {
        try body(value)
    }
}

extension ResolvedSecret: CustomStringConvertible, CustomDebugStringConvertible {
    public var description: String {
        "REDACTED"
    }

    public var debugDescription: String {
        "REDACTED"
    }
}

public struct CredentialResolutionResult: Sendable {
    public let reference: SecretReference
    public let status: CredentialResolutionStatus
    public let secret: ResolvedSecret?
    public let error: CredentialError?

    public var isResolved: Bool {
        status == .resolved && secret != nil
    }

    public init(
        reference: SecretReference,
        status: CredentialResolutionStatus,
        secret: ResolvedSecret? = nil,
        error: CredentialError? = nil
    ) {
        self.reference = reference
        self.status = status
        self.secret = secret
        self.error = error
    }

    public static func resolved(_ secret: ResolvedSecret, reference: SecretReference) -> CredentialResolutionResult {
        CredentialResolutionResult(reference: reference, status: .resolved, secret: secret)
    }

    public static func missing(reference: SecretReference) -> CredentialResolutionResult {
        CredentialResolutionResult(
            reference: reference,
            status: .missing,
            error: .missingSecret(referenceID: reference.id)
        )
    }

    public static func denied(reference: SecretReference) -> CredentialResolutionResult {
        CredentialResolutionResult(
            reference: reference,
            status: .denied,
            error: .accessDenied(referenceID: reference.id)
        )
    }

    public static func expired(reference: SecretReference) -> CredentialResolutionResult {
        CredentialResolutionResult(
            reference: reference,
            status: .expired,
            error: .expiredCredential(referenceID: reference.id)
        )
    }

    public static func unsupported(reference: SecretReference, kind: CredentialKind? = nil) -> CredentialResolutionResult {
        CredentialResolutionResult(
            reference: reference,
            status: .unsupported,
            error: .unsupportedCredentialKind(referenceID: reference.id, kind: kind ?? reference.credentialKind)
        )
    }

    public static func failed(reference: SecretReference, error: CredentialError) -> CredentialResolutionResult {
        CredentialResolutionResult(reference: reference, status: .failed, error: error)
    }
}
