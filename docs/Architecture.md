# Architecture

- Swift 6
- SwiftUI only
- MVVM by feature
- SwiftData for local persistence
- CloudKit-ready persistence and sync boundaries
- Protocol-based dependency injection
- async/await for asynchronous work

## Canonical Root

The canonical project root is the repository root.

Any prior prototype package is superseded by this repository root. Active development should target the canonical root to avoid divergent app shells, docs, tests, and package layouts.

The Swift package root is `App/` inside the canonical project root.

## Internal Plugin Architecture

Event Intelligence Network uses private internal Swift plugins so new intelligence modules can be added without rewriting the core app. These are app modules, not public Codex marketplace plugins.

Core plugin protocols live under `App/Sources/EventIntelligenceNetwork/Core/Plugins`.
Source adapter protocols and policies live under `App/Sources/EventIntelligenceNetwork/Core/Sources`.
Credential vault abstractions live under `App/Sources/EventIntelligenceNetwork/Core/Credentials`.
Source normalization contracts live under `App/Sources/EventIntelligenceNetwork/Core/Normalization`.
Pipeline orchestration lives under `App/Sources/EventIntelligenceNetwork/Core/Pipeline`.
Scoring primitives live under `App/Sources/EventIntelligenceNetwork/Core/Scoring`.
Shared intelligence and evidence models live under `App/Sources/EventIntelligenceNetwork/Models`.
SwiftUI plugin-management views live under `App/Sources/EventIntelligenceNetwork/Features/Plugins`.
Concrete example plugins and adapters live under `App/Sources/EventIntelligenceNetwork/Plugins/Example`.
The first real source-backed slice lives under `App/Sources/EventIntelligenceNetwork/Plugins/HackerNews` with dashboard views and the manual-refresh view model under `App/Sources/EventIntelligenceNetwork/Features/Dashboard`.

## Source Adapter Flow

Source adapters sit below signal plugins and standardize external source access before real APIs are added:

`ExternalSourceAdapter` -> `SourceFetchResult` -> `SourceNormalizer` -> `RawSignal` / `NormalizedSignal` / evidence graph seeds -> `SignalSourcePlugin` -> `IntelligencePipeline`

Adapters own source fetch concerns: request envelopes, credential requirements, rate-limit policy, retry policy, response metadata, health status, and normalized source errors.

Source normalizers own source payload parsing, schema-version checks, strict/lenient handling, quality reporting, and conversion into shared EIN domain objects.

Signal plugins consume adapter and normalizer outputs and remain focused on plugin-level ingestion into the pipeline.

## Source Normalization Flow

Source normalization is the stable boundary between messy external payloads and EIN intelligence models:

`SourceFetchResult` / `FetchExecutionResult` -> `NormalizationInput` -> `SourceNormalizer` -> `NormalizationOutput`

`NormalizationOutput` can carry `RawSignal`, `NormalizedSignal`, `EvidenceItem`, `EntityNode`, and `EventNode` values. It also carries warnings, structured `NormalizationError` values, and a `NormalizationQualityReport`.

Schema versions protect the app from API drift. A source can evolve from one payload shape to another without forcing every plugin to guess which fields are safe to parse.

Strict mode rejects missing or malformed required fields. Lenient mode can emit partial outputs with warnings and lower quality scores, which is useful for dashboards and exploratory feeds where imperfect signals still have value.

## Credential Vault Boundary

Adapters and plugins must depend on `SecretReference` values, not raw secret strings.

`CredentialVault` resolves a `SecretReference` into a `CredentialResolutionResult`. If resolution succeeds, the value is wrapped in `ResolvedSecret`, whose string and debug descriptions are redacted to reduce accidental logging risk.

`WritableCredentialVault` adds explicit store/delete operations for credential stores that can persist secret material. `PluginSecretStore` is a plugin-scoped convenience wrapper over that writable vault boundary; it does not replace the vault.

`EnvironmentCredentialStore` supports local development by reading named environment variables from an injected dictionary or `ProcessInfo.processInfo.environment`.

`MockCredentialStore` is actor-backed and exists for tests.

`KeychainCredentialStore` is a boundary stub for future Apple Keychain integration and currently returns unsupported.

## Pipeline Flow

`IntelligencePipeline` is the repeatable execution layer:

1. Enabled `SignalSourcePlugin` modules fetch or receive source material.
2. Source plugins normalize `RawSignal` values into shared `NormalizedSignal` records.
3. Enabled `AnalysisPlugin` modules score normalized signals and attach evidence.
4. Enabled `OutputPlugin` modules turn analyses into `OpportunityCandidate` values.
5. The pipeline returns `PipelineRunResult` with normalized signals, analyzed signals, opportunities, per-plugin `PipelineStageResult` records, and preserved `PipelineError` values.

Plugin failures are isolated at the stage boundary. One failed source, analysis, or output plugin does not crash the full run.

## Registry Boundaries

`SourceAdapterRegistry` is an actor. It owns adapter registration, duplicate source ID protection, adapter lookup, health checks, and fetch dispatch.

`NormalizationRegistry` is an actor. It owns source-normalizer registration, duplicate source ID protection, normalizer lookup, and deterministic normalization dispatch.

`PluginRegistry` is an actor. It owns registration, type-specific retrieval, configuration, enable/disable state, local non-sensitive configuration persistence, plugin-scoped secret access, duplicate ID protection, metadata validation, permission validation, individual plugin execution, and last-run status.

`PluginConfigurationStore` persists non-sensitive plugin settings as local JSON. It may store enabled flags, feature flags, refresh intervals, source labels, and other non-sensitive options. It must not store API keys, tokens, credentials, private endpoints, source data, or other secret material.

`PluginSecretStore` handles plugin-scoped secret save/load/delete by creating `SecretReference` values and delegating to `WritableCredentialVault`.

`IntelligencePipeline` owns orchestration and deterministic stage order. It executes signal source plugins first, analysis plugins second, and output plugins third. Within each stage, plugins are ordered by stable plugin ID.

## Credentials, Rate Limits, and Retries

`CredentialPolicy` models what a source needs and may point to a `SecretReference`. It does not store secrets.

`CredentialAccessPolicy` models access rules such as allowed source IDs, allowed plugin IDs, user approval, background access, read-only behavior, and expiration.

`RateLimitPolicy`, `RetryPolicy`, and `RequestPolicy` keep external-source constraints explicit before networking exists. This prevents Polymarket, Kalshi, Reddit, Hacker News, SEC, job board, app review, and news adapters from each inventing incompatible request behavior.

## Scoring and Evidence

Scoring primitives such as `SignalQualityScore`, `EvidenceStrengthScore`, `MarketRelevanceScore`, `NoveltyScore`, `UrgencyScore`, `RiskScore`, and `OpportunityScore` keep ranking and monetization logic separate from ingestion.

Evidence graph seed models (`EntityNode`, `EventNode`, `SourceNode`, `EvidenceEdge`, and `SignalRelationship`) prepare the domain layer for traceable paid reports without adding a graph database yet.

## Dashboard Refresh Boundary

The dashboard is a proof-of-concept inspection surface, not a background ingestion system. `DashboardViewModel` can start with demo candidates and refresh Hacker News only after explicit user action. Refresh uses the existing Hacker News adapter, normalizer, live-evaluation runner, and mapper path. It does not persist results, schedule polling, store credentials, or add accounts.

Tests inject fixture refresh closures or mock transports only. Live network remains outside tests.

## External APIs Deferred

Hacker News is the first implemented source-backed vertical slice. Its adapter follows the public Firebase API shape and can use live network only when explicitly fetched by the live runner or by the dashboard's user-triggered `Refresh HN` action. Other real APIs such as Polymarket, Kalshi, Reddit, SEC filings, job boards, and app reviews remain deferred until the HN output quality is judged.
