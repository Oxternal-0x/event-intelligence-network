import Foundation

public actor MockCredentialStore: WritableCredentialVault {
    private var secrets: [String: ResolvedSecret] = [:]
    private var deniedReferenceIDs: Set<String> = []
    private var unsupportedReferenceIDs: Set<String> = []
    private let now: @Sendable () -> Date

    public init(now: @escaping @Sendable () -> Date = { Date() }) {
        self.now = now
    }

    public func add(_ secret: ResolvedSecret, for reference: SecretReference) {
        secrets[reference.id] = secret
        deniedReferenceIDs.remove(reference.id)
        unsupportedReferenceIDs.remove(reference.id)
    }

    public func remove(_ reference: SecretReference) {
        secrets.removeValue(forKey: reference.id)
        deniedReferenceIDs.remove(reference.id)
        unsupportedReferenceIDs.remove(reference.id)
    }

    public func deny(_ reference: SecretReference) {
        deniedReferenceIDs.insert(reference.id)
    }

    public func markUnsupported(_ reference: SecretReference) {
        unsupportedReferenceIDs.insert(reference.id)
    }

    public func resolve(_ reference: SecretReference) async -> CredentialResolutionResult {
        if let validationError = reference.validate() {
            return .failed(reference: reference, error: validationError)
        }

        if unsupportedReferenceIDs.contains(reference.id) {
            return .unsupported(reference: reference)
        }

        if deniedReferenceIDs.contains(reference.id) {
            return .denied(reference: reference)
        }

        if reference.accessPolicy.isExpired(at: now()) {
            return .expired(reference: reference)
        }

        guard let secret = secrets[reference.id] else {
            return .missing(reference: reference)
        }

        return .resolved(secret, reference: reference)
    }

    public func contains(_ reference: SecretReference) async -> Bool {
        secrets[reference.id] != nil
    }

    public func store(_ secret: ResolvedSecret, for reference: SecretReference) async -> CredentialMutationResult {
        if let validationError = reference.validate() {
            return .failed(reference: reference, error: validationError)
        }

        if unsupportedReferenceIDs.contains(reference.id) {
            return .unsupported(reference: reference)
        }

        if deniedReferenceIDs.contains(reference.id) {
            return .failed(reference: reference, error: .accessDenied(referenceID: reference.id))
        }

        if reference.accessPolicy.isExpired(at: now()) {
            return .failed(reference: reference, error: .expiredCredential(referenceID: reference.id))
        }

        add(secret, for: reference)
        return .stored(reference: reference)
    }

    public func delete(_ reference: SecretReference) async -> CredentialMutationResult {
        if let validationError = reference.validate() {
            return .failed(reference: reference, error: validationError)
        }

        remove(reference)
        return .deleted(reference: reference)
    }
}
