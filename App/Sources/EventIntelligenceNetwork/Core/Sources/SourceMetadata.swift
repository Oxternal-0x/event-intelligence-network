import Foundation

public struct SourceMetadata: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public var displayName: String
    public var description: String
    public var sourceType: SignalSourceType
    public var version: String
    public var homepageURL: URL?
    public var supportedResources: [String]

    public init(
        id: String,
        displayName: String,
        description: String,
        sourceType: SignalSourceType,
        version: String,
        homepageURL: URL? = nil,
        supportedResources: [String] = []
    ) {
        self.id = id
        self.displayName = displayName
        self.description = description
        self.sourceType = sourceType
        self.version = version
        self.homepageURL = homepageURL
        self.supportedResources = supportedResources
    }

    public func validate() throws {
        guard !id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw SourceError.invalidSourceMetadata(sourceID: id, reason: "Source id cannot be empty.")
        }

        guard !displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw SourceError.invalidSourceMetadata(sourceID: id, reason: "Source display name cannot be empty.")
        }

        guard !version.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw SourceError.invalidSourceMetadata(sourceID: id, reason: "Source version cannot be empty.")
        }
    }
}
