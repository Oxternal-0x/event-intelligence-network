# Plugins

Plugins are private app modules by default. They become public only if the project or plugin package is intentionally published or shared.

These are internal app plugins, not public Codex marketplace plugins. Polymarket, Kalshi, Reddit, Hacker News, SEC filing, job board, app review, complaint forum, startup database, and news modules should stay private unless the app source or plugin package is intentionally published.

## Plugin Types

Signal source plugins ingest normalized adapter results or local data and emit shared intelligence models.

Analysis plugins score or transform normalized signals. Common examples include sentiment scoring, market impact scoring, opportunity scoring, pain-point clustering, entity extraction, event classification, trend detection, and arbitrage detection.

Output plugins convert analyzed signals into products: dashboard sections, reports, alerts, premium briefs, opportunity exports, or API responses.

## Source Adapters vs Plugins

Source adapters sit below signal plugins. They standardize external-source fetching, request policy, credential policy, rate limits, retry settings, response envelopes, and source health.

Source normalizers sit between adapters and plugins. They parse source payloads, check schema versions, emit quality reports, and convert messy data into `RawSignal`, `NormalizedSignal`, `EvidenceItem`, `EntityNode`, and `EventNode` values.

Signal plugins should consume normalized source outputs. They should not own raw networking, credential storage, source-specific retry behavior, or ad hoc payload parsing.

## Creating a Plugin

1. Create a new folder under `App/Sources/EventIntelligenceNetwork/Plugins/<ModuleName>`.
2. Conform to one of `SignalSourcePlugin`, `AnalysisPlugin`, or `OutputPlugin`.
3. Provide stable `PluginMetadata.id`, user-facing name, description, semantic version, category, default enabled state, and required permissions.
4. For external sources, consume an `ExternalSourceAdapter` and `SourceNormalizer` instead of adding raw networking or parser logic to the plugin.
5. Emit shared models: `RawSignal`, `NormalizedSignal`, `AnalyzedSignal`, or `OpportunityCandidate`.
6. Register the plugin with `PluginRegistry`.
7. Execute production flows through `IntelligencePipeline`.


## Configuration and Secrets

Use `PluginConfiguration` for non-sensitive local settings only: enabled state, feature flags, refresh intervals, source labels, and non-sensitive options. `PluginConfigurationStore` may persist those settings as local JSON.

Use `PluginSecretStore` for plugin-scoped secret convenience APIs. It wraps the canonical Credential Vault boundary and should be backed by a writable credential store such as `MockCredentialStore` in tests or a future real `KeychainCredentialStore` implementation.

Do not put API keys, bearer tokens, OAuth tokens, credentials, private endpoints, wallet material, database passwords, or session tokens in `PluginConfiguration.options`. Sensitive-looking option keys are rejected during Codable snapshots and before configuration JSON is written.

Example:

```swift
let registry = PluginRegistry()
try await registry.register(ExampleSignalPlugin(sourceAdapter: ExampleSourceAdapter()))
try await registry.register(ExampleAnalysisPlugin())
try await registry.register(ExampleOutputPlugin())

let pipeline = IntelligencePipeline(registry: registry)
let result = await pipeline.run(context: .test)
let opportunities = result.opportunities
```

## Pipeline Stages

`SignalSourcePlugin` emits normalized source intelligence.

`AnalysisPlugin` receives the aggregate normalized signal set and emits `AnalyzedSignal` values with `SignalScore` and evidence.

`OutputPlugin` receives aggregate analyses and emits user-facing `OpportunityCandidate` values.

Each plugin execution creates a `PipelineStageResult`. Failures are captured as `PipelineError` values and do not crash the full run. This matters for real external sources because one unavailable API or malformed feed should not suppress every other source.

## Monetization Path

The architecture supports paid modules by keeping ingestion, analysis, and output concerns separate. A future premium module can package a source adapter, a source plugin, an analysis plugin, and one or more output plugins for prediction-market intelligence, startup opportunity discovery, enterprise pain-point reporting, demand tracking, finance event detection, or event briefings.

Scoring models support premium ranking logic without hardcoding commercial decisions into UI code. Evidence graph models support traceable reports where every claim can point back to sources, entities, events, relationships, and confidence scores.

## Deferred API Work

Do not add Polymarket, Kalshi, Reddit, SEC, job board, or app review integrations directly yet. The foundation now supports a full vertical slice, so the next implementation should start with a low-risk source such as Hacker News or app reviews before higher-risk prediction-market APIs.
