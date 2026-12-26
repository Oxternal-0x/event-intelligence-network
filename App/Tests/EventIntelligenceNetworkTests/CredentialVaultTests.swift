import XCTest
@testable import EventIntelligenceNetwork

final class CredentialVaultTests: XCTestCase {
    private static let fixedDate = Date(timeIntervalSince1970: 1_800_200_000)
    private static let laterDate = Date(timeIntervalSince1970: 1_800_200_500)

    func testSecretReferenceValueBehavior() {
        let policy = CredentialAccessPolicy(
            allowedSourceIDs: ["source.polymarket"],
            allowedPluginIDs: ["plugin.prediction-market"],
            requiresUserApproval: true,
            allowsBackgroundAccess: false,
            isReadOnly: true,
            expiresAt: Self.laterDate
        )
        let reference = SecretReference(
            id: "secret:polymarket-api",
            providerName: "Polymarket",
            credentialKind: .apiKey,
            environmentVariableName: "POLYMARKET_API_KEY",
            keychainAccount: nil,
            keychainService: nil,
            label: "Polymarket API key",
            createdAt: Self.fixedDate,
            lastUsedAt: nil,
            accessPolicy: policy
        )

        XCTAssertEqual(reference.id, "secret:polymarket-api")
        XCTAssertEqual(reference.providerName, "Polymarket")
        XCTAssertEqual(reference.credentialKind, .apiKey)
        XCTAssertEqual(reference.environmentVariableName, "POLYMARKET_API_KEY")
        XCTAssertEqual(reference.accessPolicy, policy)
    }

    func testCredentialKindModeling() {
        let kinds: Set<CredentialKind> = [
            .none,
            .apiKey,
            .bearerToken,
            .oauthToken,
            .sessionToken,
            .walletPrivateKey,
            .usernamePassword,
            .unsupported
        ]

        XCTAssertEqual(kinds.count, 8)
        XCTAssertEqual(CredentialKind.bearerToken.rawValue, "bearer-token")
    }

    func testAccessPolicyModeling() {
        let policy = CredentialAccessPolicy(
            allowedSourceIDs: ["source.sec"],
            allowedPluginIDs: ["plugin.filings"],
            requiresUserApproval: true,
            allowsBackgroundAccess: false,
            isReadOnly: true,
            expiresAt: Self.laterDate
        )

        XCTAssertTrue(policy.allows(sourceID: "source.sec", pluginID: "plugin.filings", at: Self.fixedDate, userApproved: true))
        XCTAssertFalse(policy.allows(sourceID: "source.sec", pluginID: "plugin.filings", at: Self.fixedDate, userApproved: false))
        XCTAssertFalse(policy.allows(sourceID: "source.other", pluginID: "plugin.filings", at: Self.fixedDate, userApproved: true))
        XCTAssertFalse(policy.allows(sourceID: "source.sec", pluginID: "plugin.other", at: Self.fixedDate, userApproved: true))
        XCTAssertFalse(policy.allows(sourceID: "source.sec", pluginID: "plugin.filings", at: Self.laterDate.addingTimeInterval(1), userApproved: true))
    }

    func testMockCredentialResolutionSuccess() async throws {
        let store = MockCredentialStore()
        let reference = makeReference()
        await store.add(ResolvedSecret(unsafeValue: "unit-test-value"), for: reference)

        let result = await store.resolve(reference)

        XCTAssertEqual(result.status, .resolved)
        XCTAssertTrue(result.isResolved)
        XCTAssertEqual(result.secret?.description, "REDACTED")
        let value = try XCTUnwrap(result.secret).withSecret { $0 }
        XCTAssertEqual(value, "unit-test-value")
    }

    func testMockCredentialMissingResult() async {
        let store = MockCredentialStore()
        let reference = makeReference()

        let result = await store.resolve(reference)

        XCTAssertEqual(result.status, .missing)
        XCTAssertNil(result.secret)
        XCTAssertEqual(result.error, .missingSecret(referenceID: reference.id))
    }

    func testMockCredentialDeniedResult() async {
        let store = MockCredentialStore()
        let reference = makeReference()
        await store.add(ResolvedSecret(unsafeValue: "unit-test-value"), for: reference)
        await store.deny(reference)

        let result = await store.resolve(reference)

        XCTAssertEqual(result.status, .denied)
        XCTAssertNil(result.secret)
        XCTAssertEqual(result.error, .accessDenied(referenceID: reference.id))
    }

    func testMockCredentialExpiredResult() async {
        let store = MockCredentialStore()
        let reference = makeReference(
            accessPolicy: CredentialAccessPolicy(expiresAt: Date(timeIntervalSince1970: 0))
        )
        await store.add(ResolvedSecret(unsafeValue: "unit-test-value"), for: reference)

        let result = await store.resolve(reference)

        XCTAssertEqual(result.status, .expired)
        XCTAssertNil(result.secret)
        XCTAssertEqual(result.error, .expiredCredential(referenceID: reference.id))
    }

    func testEnvironmentCredentialMissingResult() async {
        let store = EnvironmentCredentialStore(environment: [:])
        let reference = makeReference(environmentVariableName: "EIN_TEST_TOKEN")

        let result = await store.resolve(reference)
        let containsReference = await store.contains(reference)

        XCTAssertEqual(result.status, .missing)
        XCTAssertFalse(containsReference)
    }

    func testEnvironmentCredentialSuccessWithInjectedEnvironment() async throws {
        let store = EnvironmentCredentialStore(environment: ["EIN_TEST_TOKEN": "unit-test-value"])
        let reference = makeReference(environmentVariableName: "EIN_TEST_TOKEN")

        let result = await store.resolve(reference)
        let containsReference = await store.contains(reference)

        XCTAssertEqual(result.status, .resolved)
        XCTAssertTrue(containsReference)
        let value = try XCTUnwrap(result.secret).withSecret { $0 }
        XCTAssertEqual(value, "unit-test-value")
    }

    func testKeychainStoreBoundaryBehavior() async {
        let store = KeychainCredentialStore()
        let reference = makeReference(
            credentialKind: .apiKey,
            keychainAccount: "account",
            keychainService: "service"
        )

        let result = await store.resolve(reference)
        let containsReference = await store.contains(reference)

        XCTAssertEqual(result.status, .unsupported)
        XCTAssertFalse(containsReference)
    }

    func testCredentialPolicyIntegrationWithSourceAdapterPolicy() {
        let reference = makeReference()
        let policy = CredentialPolicy(
            requirement: .apiKeyRequired,
            secretReference: reference
        )

        XCTAssertEqual(policy.requiredCredentialKind, .apiKey)
        XCTAssertEqual(policy.secretReference, reference)
        XCTAssertFalse(policy.storesSecretMaterial)
        XCTAssertEqual(ExampleSourceAdapter().credentialPolicy.requiredCredentialKind, .none)
    }

    private func makeReference(
        credentialKind: CredentialKind = .apiKey,
        environmentVariableName: String? = nil,
        keychainAccount: String? = nil,
        keychainService: String? = nil,
        accessPolicy: CredentialAccessPolicy = .allowLocalDevelopment
    ) -> SecretReference {
        SecretReference(
            id: "secret:test",
            providerName: "Test Provider",
            credentialKind: credentialKind,
            environmentVariableName: environmentVariableName,
            keychainAccount: keychainAccount,
            keychainService: keychainService,
            label: "Test credential",
            createdAt: Self.fixedDate,
            lastUsedAt: nil,
            accessPolicy: accessPolicy
        )
    }
}
