import XCTest
@testable import EventIntelligenceNetwork

final class PluginSecretStoreTests: XCTestCase {
    private let pluginID = "ein.test.source.registry-secrets"
    private let fixedDate = Date(timeIntervalSince1970: 1_800_300_000)

    func testPluginConfigurationStoreRejectsSensitiveOptionKeys() throws {
        let storeURL = try makeTemporaryStoreURL()
        let store = PluginConfigurationStore(fileURL: storeURL)

        XCTAssertThrowsError(
            try store.save([
                pluginID: PluginConfiguration(
                    options: [
                        "apiKey": "fixture-secret-material",
                        "sourceLabel": "Research Feed"
                    ]
                )
            ])
        ) { error in
            guard case PluginConfigurationStoreError.sensitiveOptionKey(let rejectedPluginID, let optionKey) = error else {
                return XCTFail("Expected sensitive option key error, got \(error).")
            }

            XCTAssertEqual(rejectedPluginID, pluginID)
            XCTAssertEqual(optionKey, "apiKey")
        }

        XCTAssertFalse(FileManager.default.fileExists(atPath: storeURL.path))
    }

    func testPluginConfigurationCodableSnapshotsRejectSensitiveOptionKeys() throws {
        let configuration = PluginConfiguration(
            options: [
                "accessToken": "fixture-secret-material",
                "sourceLabel": "Research Feed"
            ]
        )

        XCTAssertThrowsError(try JSONEncoder().encode(configuration)) { error in
            guard case PluginConfigurationError.sensitiveOptionKey(let optionKey) = error else {
                return XCTFail("Expected sensitive option key error, got \(error).")
            }

            XCTAssertEqual(optionKey, "accessToken")
        }
    }

    func testPluginScopedSecretStoreSavesLoadsAndDeletesUsingCredentialVault() async throws {
        let vault = MockCredentialStore()
        let currentDate = fixedDate
        let store = CredentialVaultPluginSecretStore(vault: vault, now: { currentDate })
        let key = "apiToken"

        try await store.saveSecret(
            ResolvedSecret(unsafeValue: "fixture-secret-material"),
            forPluginID: pluginID,
            key: key,
            kind: .apiKey
        )

        let loaded = try await store.loadSecret(forPluginID: pluginID, key: key, kind: .apiKey)
        XCTAssertEqual(loaded.status, .resolved)
        XCTAssertEqual(loaded.secret?.description, "REDACTED")
        let loadedValue = try XCTUnwrap(loaded.secret).withSecret { $0 }
        XCTAssertEqual(loadedValue, "fixture-secret-material")

        try await store.deleteSecret(forPluginID: pluginID, key: key, kind: .apiKey)

        let deleted = try await store.loadSecret(forPluginID: pluginID, key: key, kind: .apiKey)
        XCTAssertEqual(deleted.status, .missing)
    }

    func testRegistryKeepsConfigurationJSONAndPluginSecretsSeparate() async throws {
        let storeURL = try makeTemporaryStoreURL()
        let configurationStore = PluginConfigurationStore(fileURL: storeURL)
        let vault = MockCredentialStore()
        let currentDate = fixedDate
        let pluginSecretStore = CredentialVaultPluginSecretStore(vault: vault, now: { currentDate })
        let registry = PluginRegistry(
            configurationStore: configurationStore,
            pluginSecretStore: pluginSecretStore
        )
        let plugin = SecretRegistrySignalPlugin()

        try await registry.register(plugin)
        try await registry.updateConfiguration(
            PluginConfiguration(
                isEnabled: true,
                options: ["sourceLabel": "Private research feed"]
            ),
            forPluginID: plugin.metadata.id
        )
        try await registry.updateSecret(
            ResolvedSecret(unsafeValue: "fixture-secret-material"),
            forPluginID: plugin.metadata.id,
            key: "apiToken",
            kind: .apiKey
        )

        let secretResult = try await registry.secret(
            forPluginID: plugin.metadata.id,
            key: "apiToken",
            kind: .apiKey
        )
        XCTAssertEqual(secretResult.status, .resolved)

        let json = try String(contentsOf: storeURL, encoding: .utf8)
        XCTAssertTrue(json.contains("sourceLabel"))
        XCTAssertFalse(json.contains("apiToken"))
        XCTAssertFalse(json.contains("fixture-secret-material"))

        try await registry.deleteSecret(forPluginID: plugin.metadata.id, key: "apiToken", kind: .apiKey)
        let deletedResult = try await registry.secret(
            forPluginID: plugin.metadata.id,
            key: "apiToken",
            kind: .apiKey
        )
        XCTAssertEqual(deletedResult.status, .missing)
    }

    func testRegistryDoesNotMigrateLegacySecretsFromConfigurationJSON() async throws {
        let storeURL = try makeTemporaryStoreURL()
        let store = PluginConfigurationStore(fileURL: storeURL)
        let vault = MockCredentialStore()
        let currentDate = fixedDate
        let pluginSecretStore = CredentialVaultPluginSecretStore(vault: vault, now: { currentDate })
        let plugin = SecretRegistrySignalPlugin()
        let legacyJSON = """
        {
          "schemaVersion" : 1,
          "configurations" : {
            "\(plugin.metadata.id)" : {
              "approvedPermissions" : [],
              "featureFlags" : {},
              "isEnabled" : true,
              "options" : {
                "apiToken" : "legacy-secret-material"
              }
            }
          }
        }
        """
        try Data(legacyJSON.utf8).write(to: storeURL, options: .atomic)

        let registry = PluginRegistry(configurationStore: store, pluginSecretStore: pluginSecretStore)
        try await registry.register(plugin)

        let configuration = try await registry.configuration(forPluginID: plugin.metadata.id)
        XCTAssertTrue(configuration.options.isEmpty)

        try await registry.setPluginEnabled(id: plugin.metadata.id, isEnabled: false)

        let rewrittenJSON = try String(contentsOf: storeURL, encoding: .utf8)
        XCTAssertFalse(rewrittenJSON.contains("apiToken"))
        XCTAssertFalse(rewrittenJSON.contains("legacy-secret-material"))
    }

    private func makeTemporaryStoreURL() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("EventIntelligenceNetworkTests", isDirectory: true)
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: directory)
        }
        return directory.appendingPathComponent("PluginConfigurations.json")
    }
}

private struct SecretRegistrySignalPlugin: SignalSourcePlugin {
    let metadata = PluginMetadata(
        id: "ein.test.source.registry-secrets",
        name: "Registry Secrets Source",
        description: "Exercises registry secret storage boundaries.",
        version: "0.1.0",
        category: .signalSource
    )

    let sourceType: SignalSourceType = "registry-secrets"

    func fetchRawSignals(context: PluginExecutionContext) async throws -> [RawSignal] {
        []
    }

    func normalize(rawSignal: RawSignal, context: PluginExecutionContext) async throws -> NormalizedSignal {
        throw PluginError.executionFailed(pluginID: metadata.id, reason: "Fixture should not normalize.")
    }
}
