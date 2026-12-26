import Foundation

public struct SourceSchemaVersion: Codable, Hashable, Comparable, Sendable {
    public let sourceID: String
    public let major: Int
    public let minor: Int
    public let patch: Int
    public let rawLabel: String

    public init(
        sourceID: String,
        major: Int,
        minor: Int,
        patch: Int,
        rawLabel: String? = nil
    ) {
        self.sourceID = sourceID
        self.major = max(major, 0)
        self.minor = max(minor, 0)
        self.patch = max(patch, 0)
        self.rawLabel = rawLabel ?? "\(max(major, 0)).\(max(minor, 0)).\(max(patch, 0))"
    }

    public static func < (lhs: SourceSchemaVersion, rhs: SourceSchemaVersion) -> Bool {
        if lhs.sourceID != rhs.sourceID {
            return lhs.sourceID < rhs.sourceID
        }

        if lhs.major != rhs.major {
            return lhs.major < rhs.major
        }

        if lhs.minor != rhs.minor {
            return lhs.minor < rhs.minor
        }

        if lhs.patch != rhs.patch {
            return lhs.patch < rhs.patch
        }

        return lhs.rawLabel < rhs.rawLabel
    }
}
