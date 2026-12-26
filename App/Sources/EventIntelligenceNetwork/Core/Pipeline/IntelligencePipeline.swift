import Foundation

public struct IntelligencePipeline: Sendable {
    private let registry: PluginRegistry

    public init(registry: PluginRegistry) {
        self.registry = registry
    }

    public func run(context: PluginExecutionContext) async -> PipelineRunResult {
        let startedAt = context.now
        var normalizedSignals: [NormalizedSignal] = []
        var analyzedSignals: [AnalyzedSignal] = []
        var opportunities: [OpportunityCandidate] = []
        var stageResults: [PipelineStageResult] = []

        let sourceStates = await registry.pluginStates(category: .signalSource)
        for state in sourceStates {
            guard state.configuration.isEnabled else {
                stageResults.append(skippedResult(for: state, stage: .signalSource, context: context))
                continue
            }

            do {
                let signals = try await registry.runSignalPlugin(id: state.id, context: context)
                normalizedSignals.append(contentsOf: signals)
                stageResults.append(successResult(for: state, stage: .signalSource, outputCount: signals.count, context: context))
            } catch {
                stageResults.append(failureResult(for: state, stage: .signalSource, error: error, context: context))
            }
        }

        let analysisStates = await registry.pluginStates(category: .analysis)
        for state in analysisStates {
            guard state.configuration.isEnabled else {
                stageResults.append(skippedResult(for: state, stage: .analysis, context: context))
                continue
            }

            do {
                let analyses = try await registry.runAnalysisPlugin(id: state.id, signals: normalizedSignals, context: context)
                analyzedSignals.append(contentsOf: analyses)
                stageResults.append(successResult(for: state, stage: .analysis, outputCount: analyses.count, context: context))
            } catch {
                stageResults.append(failureResult(for: state, stage: .analysis, error: error, context: context))
            }
        }

        let outputStates = await registry.pluginStates(category: .output)
        for state in outputStates {
            guard state.configuration.isEnabled else {
                stageResults.append(skippedResult(for: state, stage: .output, context: context))
                continue
            }

            do {
                let generatedOpportunities = try await registry.runOutputPlugin(id: state.id, analyses: analyzedSignals, context: context)
                opportunities.append(contentsOf: generatedOpportunities)
                stageResults.append(successResult(for: state, stage: .output, outputCount: generatedOpportunities.count, context: context))
            } catch {
                stageResults.append(failureResult(for: state, stage: .output, error: error, context: context))
            }
        }

        return PipelineRunResult(
            runID: context.runID,
            startedAt: startedAt,
            completedAt: context.now,
            normalizedSignals: normalizedSignals,
            analyzedSignals: analyzedSignals,
            opportunities: opportunities,
            stageResults: stageResults
        )
    }

    private func successResult(
        for state: PluginRegistry.PluginState,
        stage: PipelineStage,
        outputCount: Int,
        context: PluginExecutionContext
    ) -> PipelineStageResult {
        PipelineStageResult(
            stage: stage,
            pluginID: state.id,
            pluginName: state.metadata.name,
            status: .succeeded,
            outputCount: outputCount,
            startedAt: context.now,
            completedAt: context.now
        )
    }

    private func skippedResult(
        for state: PluginRegistry.PluginState,
        stage: PipelineStage,
        context: PluginExecutionContext
    ) -> PipelineStageResult {
        PipelineStageResult(
            stage: stage,
            pluginID: state.id,
            pluginName: state.metadata.name,
            status: .skipped,
            outputCount: 0,
            startedAt: context.now,
            completedAt: context.now
        )
    }

    private func failureResult(
        for state: PluginRegistry.PluginState,
        stage: PipelineStage,
        error: Error,
        context: PluginExecutionContext
    ) -> PipelineStageResult {
        let pipelineError = PipelineError(
            pluginID: state.id,
            pluginName: state.metadata.name,
            stage: stage,
            message: Self.errorMessage(from: error),
            underlyingErrorType: String(describing: type(of: error))
        )

        return PipelineStageResult(
            stage: stage,
            pluginID: state.id,
            pluginName: state.metadata.name,
            status: .failed,
            outputCount: 0,
            startedAt: context.now,
            completedAt: context.now,
            error: pipelineError
        )
    }

    private static func errorMessage(from error: Error) -> String {
        if let localizedError = error as? LocalizedError,
           let description = localizedError.errorDescription,
           !description.isEmpty {
            return description
        }

        return String(describing: error)
    }
}
