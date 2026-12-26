import Foundation

public enum PipelineStage: String, CaseIterable, Codable, Hashable, Sendable {
    case signalSource = "signal-source"
    case analysis
    case output

    public var displayName: String {
        switch self {
        case .signalSource:
            "Signal Source"
        case .analysis:
            "Analysis"
        case .output:
            "Output"
        }
    }
}

public enum PipelineStageStatus: String, Codable, Hashable, Sendable {
    case succeeded
    case failed
    case skipped
}

public struct PipelineStageResult: Identifiable, Codable, Hashable, Sendable {
    public var id: String {
        "\(stage.rawValue):\(pluginID)"
    }

    public let stage: PipelineStage
    public let pluginID: String
    public let pluginName: String
    public let status: PipelineStageStatus
    public let outputCount: Int
    public let startedAt: Date
    public let completedAt: Date
    public let error: PipelineError?

    public init(
        stage: PipelineStage,
        pluginID: String,
        pluginName: String,
        status: PipelineStageStatus,
        outputCount: Int,
        startedAt: Date,
        completedAt: Date,
        error: PipelineError? = nil
    ) {
        self.stage = stage
        self.pluginID = pluginID
        self.pluginName = pluginName
        self.status = status
        self.outputCount = outputCount
        self.startedAt = startedAt
        self.completedAt = completedAt
        self.error = error
    }
}
