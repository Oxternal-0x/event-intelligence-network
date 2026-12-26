import Foundation

public enum PluginConfigurationError: Error, Equatable, Sendable {
    case sensitiveOptionKey(optionKey: String)
}

extension PluginConfigurationError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .sensitiveOptionKey(let optionKey):
            "Sensitive plugin configuration option key rejected: \(optionKey)"
        }
    }
}

public struct PluginConfiguration: Codable, Hashable, Sendable {
    public var isEnabled: Bool
    public var featureFlags: [String: Bool]
    public var options: [String: String]
    public var approvedPermissions: Set<PluginPermission>

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case featureFlags
        case options
        case approvedPermissions
    }

    public init(
        isEnabled: Bool = true,
        featureFlags: [String: Bool] = [:],
        options: [String: String] = [:],
        approvedPermissions: Set<PluginPermission> = []
    ) {
        self.isEnabled = isEnabled
        self.featureFlags = featureFlags
        self.options = options
        self.approvedPermissions = approvedPermissions
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedOptions = try container.decodeIfPresent([String: String].self, forKey: .options) ?? [:]
        try Self.validateNonSensitiveOptions(decodedOptions)

        self.isEnabled = try container.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? true
        self.featureFlags = try container.decodeIfPresent([String: Bool].self, forKey: .featureFlags) ?? [:]
        self.options = decodedOptions
        self.approvedPermissions = try container.decodeIfPresent(
            Set<PluginPermission>.self,
            forKey: .approvedPermissions
        ) ?? []
    }

    public func encode(to encoder: Encoder) throws {
        try Self.validateNonSensitiveOptions(options)

        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(isEnabled, forKey: .isEnabled)
        try container.encode(featureFlags, forKey: .featureFlags)
        try container.encode(options, forKey: .options)
        try container.encode(approvedPermissions, forKey: .approvedPermissions)
    }

    static func sensitiveOptionKey(in options: [String: String]) -> String? {
        options.keys.sorted().first(where: isSensitiveOptionKey)
    }

    private static func validateNonSensitiveOptions(_ options: [String: String]) throws {
        if let optionKey = sensitiveOptionKey(in: options) {
            throw PluginConfigurationError.sensitiveOptionKey(optionKey: optionKey)
        }
    }

    private static func isSensitiveOptionKey(_ optionKey: String) -> Bool {
        let normalizedKey = optionKey
            .lowercased()
            .filter { $0.isLetter || $0.isNumber }
        let sensitiveFragments = [
            "apikey",
            "authorization",
            "bearer",
            "credential",
            "endpoint",
            "password",
            "privateendpoint",
            "secret",
            "token"
        ]

        return sensitiveFragments.contains { normalizedKey.contains($0) }
    }
}

public enum PluginRunState: String, Codable, Hashable, Sendable {
    case never
    case running
    case succeeded
    case failed
    case skipped

    public var displayName: String {
        switch self {
        case .never:
            "Never Run"
        case .running:
            "Running"
        case .succeeded:
            "Succeeded"
        case .failed:
            "Failed"
        case .skipped:
            "Skipped"
        }
    }
}

public struct PluginRunStatus: Codable, Hashable, Sendable {
    public var state: PluginRunState
    public var message: String?
    public var startedAt: Date?
    public var completedAt: Date?

    public init(
        state: PluginRunState,
        message: String? = nil,
        startedAt: Date? = nil,
        completedAt: Date? = nil
    ) {
        self.state = state
        self.message = message
        self.startedAt = startedAt
        self.completedAt = completedAt
    }

    public static let never = PluginRunStatus(state: .never)
}
