import Foundation

public protocol SourceNormalizer: Sendable {
    var sourceID: String { get }
    var supportedSchemaVersions: [SourceSchemaVersion] { get }

    func normalize(
        _ input: NormalizationInput,
        context: NormalizationContext
    ) async -> NormalizationOutput
}
