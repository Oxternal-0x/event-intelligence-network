import Foundation

public enum PluginEnvironment: String, Codable, Hashable, Sendable {
    case local
    case development
    case test
    case production
}

public struct PluginExecutionContext: Codable, Hashable, Sendable {
    public var runID: UUID
    public var now: Date
    public var environment: PluginEnvironment
    public var featureFlags: [String: Bool]
    public var allowedPermissions: Set<PluginPermission>
    public var userInfo: [String: String]
    public var dataRootURL: URL?

    public init(
        runID: UUID = UUID(),
        now: Date = Date(),
        environment: PluginEnvironment = .local,
        featureFlags: [String: Bool] = [:],
        allowedPermissions: Set<PluginPermission> = [],
        userInfo: [String: String] = [:],
        dataRootURL: URL? = nil
    ) {
        self.runID = runID
        self.now = now
        self.environment = environment
        self.featureFlags = featureFlags
        self.allowedPermissions = allowedPermissions
        self.userInfo = userInfo
        self.dataRootURL = dataRootURL
    }

    public static var test: PluginExecutionContext {
        PluginExecutionContext(
            environment: .test,
            allowedPermissions: Set(PluginPermission.allCases)
        )
    }

    public func mergingFeatureFlags(_ flags: [String: Bool]) -> PluginExecutionContext {
        var copy = self
        copy.featureFlags.merge(flags) { _, new in new }
        return copy
    }

    public func granting(_ permissions: Set<PluginPermission>) -> PluginExecutionContext {
        var copy = self
        copy.allowedPermissions.formUnion(permissions)
        return copy
    }
}
