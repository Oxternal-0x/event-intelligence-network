import Foundation

public actor SourceAdapterRegistry {
    private var adapters: [String: any ExternalSourceAdapter] = [:]

    public init() {}

    public func register(_ adapter: any ExternalSourceAdapter) throws {
        try adapter.metadata.validate()

        guard adapters[adapter.metadata.id] == nil else {
            throw SourceError.duplicateSourceID(adapter.metadata.id)
        }

        adapters[adapter.metadata.id] = adapter
    }

    public func listAdapters() -> [SourceMetadata] {
        adapters.values
            .map(\.metadata)
            .sorted { $0.id < $1.id }
    }

    public func adapter(forSourceID sourceID: String) throws -> any ExternalSourceAdapter {
        guard let adapter = adapters[sourceID] else {
            throw SourceError.sourceNotFound(sourceID)
        }

        return adapter
    }

    public func healthStatus(forSourceID sourceID: String) async throws -> SourceHealthStatus {
        let adapter = try adapter(forSourceID: sourceID)
        return await adapter.healthStatus()
    }

    public func fetch(_ request: SourceRequest) async throws -> SourceFetchResult {
        let adapter = try adapter(forSourceID: request.sourceID)
        return try await adapter.fetch(request)
    }

    public func healthStatuses() async -> [SourceHealthStatus] {
        let sortedAdapters = adapters.values.sorted { $0.metadata.id < $1.metadata.id }
        var statuses: [SourceHealthStatus] = []
        statuses.reserveCapacity(sortedAdapters.count)

        for adapter in sortedAdapters {
            let status = await adapter.healthStatus()
            statuses.append(status)
        }

        return statuses
    }
}
