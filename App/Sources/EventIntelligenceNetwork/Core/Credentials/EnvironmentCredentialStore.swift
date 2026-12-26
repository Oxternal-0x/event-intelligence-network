import Foundation

public struct EnvironmentCredentialStore: CredentialVault {
    private let environment: [String: String]
    private let now: @Sendable () -> Date

    public init(
        environment: [String: String] = ProcessInfo.processInfo.environment,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.environment = environment
        self.now = now
    }

    public func resolve(_ reference: SecretReference) async -> CredentialResolutionResult {
        if let validationError = reference.validate() {
            return .failed(reference: reference, error: validationError)
        }

        if reference.accessPolicy.isExpired(at: now()) {
            return .expired(reference: reference)
        }

        guard let environmentVariableName = reference.environmentVariableName,
              !environmentVariableName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return .failed(
                reference: reference,
                error: .invalidReference(
                    referenceID: reference.id,
                    reason: "Environment credential references require an environment variable name."
                )
            )
        }

        guard let value = environment[environmentVariableName], !value.isEmpty else {
            return .missing(reference: reference)
        }

        return .resolved(ResolvedSecret(unsafeValue: value), reference: reference)
    }

    public func contains(_ reference: SecretReference) async -> Bool {
        guard let environmentVariableName = reference.environmentVariableName else {
            return false
        }

        guard let value = environment[environmentVariableName] else {
            return false
        }

        return !value.isEmpty
    }
}
