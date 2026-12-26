import Foundation

public struct PipelineError: Error, Codable, Hashable, Sendable {
    public let pluginID: String
    public let pluginName: String
    public let stage: PipelineStage
    public let message: String
    public let underlyingErrorType: String

    public init(
        pluginID: String,
        pluginName: String,
        stage: PipelineStage,
        message: String,
        underlyingErrorType: String
    ) {
        self.pluginID = pluginID
        self.pluginName = pluginName
        self.stage = stage
        self.message = message
        self.underlyingErrorType = underlyingErrorType
    }
}

extension PipelineError: LocalizedError {
    public var errorDescription: String? {
        "\(pluginName) failed during \(stage.displayName): \(message)"
    }
}
