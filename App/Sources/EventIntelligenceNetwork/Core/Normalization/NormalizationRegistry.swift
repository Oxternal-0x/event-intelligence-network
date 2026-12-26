import Foundation

public struct NormalizationRegistryEntry: Identifiable, Codable, Hashable, Sendable {
    public var id: String { sourceID }
    public let sourceID: String
    public let supportedSchemaVersions: [SourceSchemaVersion]

    public init(sourceID: String, supportedSchemaVersions: [SourceSchemaVersion]) {
        self.sourceID = sourceID
        self.supportedSchemaVersions = supportedSchemaVersions.sorted()
    }
}

public actor NormalizationRegistry {
    private var normalizers: [String: any SourceNormalizer] = [:]

    public init() {}

    public func register(
        _ normalizer: any SourceNormalizer,
        replacingExisting: Bool = false
    ) throws {
        let sourceID = normalizer.sourceID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !sourceID.isEmpty else {
            throw NormalizationError.normalizationFailed(
                sourceID: normalizer.sourceID,
                reason: "Normalizer source ID cannot be empty."
            )
        }

        if normalizers[sourceID] != nil && !replacingExisting {
            throw NormalizationError.duplicateNormalizer(sourceID: sourceID)
        }

        normalizers[sourceID] = normalizer
    }

    public func listNormalizers() -> [NormalizationRegistryEntry] {
        normalizers.values
            .map {
                NormalizationRegistryEntry(
                    sourceID: $0.sourceID,
                    supportedSchemaVersions: $0.supportedSchemaVersions
                )
            }
            .sorted { $0.sourceID < $1.sourceID }
    }

    public func normalizer(forSourceID sourceID: String) throws -> any SourceNormalizer {
        guard let normalizer = normalizers[sourceID] else {
            throw NormalizationError.normalizerNotFound(sourceID: sourceID)
        }

        return normalizer
    }

    public func normalize(
        _ input: NormalizationInput,
        context: NormalizationContext
    ) async -> NormalizationOutput {
        guard let normalizer = normalizers[input.sourceID] else {
            return .failure(
                input: input,
                errors: [.normalizerNotFound(sourceID: input.sourceID)]
            )
        }

        return await normalizer.normalize(input, context: context)
    }
}
