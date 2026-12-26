# Source Normalization

Source normalization is the boundary where raw source payloads become stable EIN domain objects.

## Why It Exists

Adapters fetch data. Plugins orchestrate intelligence. Normalizers parse payloads.

Keeping these responsibilities separate prevents source-specific parsing logic from spreading across plugins and pipeline stages. It also gives each source a consistent place to handle malformed payloads, schema drift, partial data, and trust scoring.

## Flow

`SourceFetchResult` / `FetchExecutionResult`

`NormalizationInput`

`SourceNormalizer`

`NormalizationOutput`

`RawSignal / NormalizedSignal / EvidenceItem / EntityNode / EventNode`

`SignalSourcePlugin`

`IntelligencePipeline`

## Core Types

`SourceSchemaVersion` identifies a payload shape by source ID and semantic version. This protects EIN from API drift when a source changes field names, optionality, or nesting.

`SourcePayloadEnvelope` preserves payload metadata such as source ID, content type, schema version, fetch timestamp, hash, size, source URL, and metadata keys without storing secrets.

`NormalizationInput` carries the raw payload string or data, fetch reference, source metadata, request ID, trace ID, warnings, and schema version.

`NormalizationOutput` carries produced signals, evidence, extracted entities, extracted events, quality report, warnings, and structured errors.

`NormalizationQualityReport` records parse success, schema confidence, missing and malformed field counts, evidence completeness, entity extraction confidence, event extraction confidence, and overall confidence.

`NormalizationRegistry` is actor-backed and owns normalizer registration, duplicate source ID protection, lookup, and normalization dispatch.

## Strict vs Lenient

Strict mode rejects missing or malformed required fields. This is appropriate for paid reports, repeatable exports, and high-trust analysis.

Lenient mode can emit partial outputs with warnings and lower quality scores. This is useful for exploratory feeds, dashboards, early discovery, and noisy sources where partial information still has value.

## Trust And Monetization

Quality reports support trust and monetization by making signal reliability visible. Paid reports can prefer strict normalization and high confidence thresholds, while discovery surfaces can show lower-confidence signals with evidence and caveats.

Evidence items, entity extractions, and event extractions prepare each normalized signal for traceable reports where claims can point back to source payloads, source schema versions, and confidence scores.

## Deferred APIs

Real APIs are deferred until this contract is tested because external data sources are messy. Polymarket, Kalshi, Reddit, Hacker News, SEC filings, app reviews, and customer complaint forums should each enter through:

`adapter -> normalizer -> plugin -> pipeline`

The next implementation should prove that path with a low-risk source such as Hacker News or app reviews before adding higher-risk prediction-market integrations.
