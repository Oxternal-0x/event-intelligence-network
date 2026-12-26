# Source Adapters

Source adapters provide the reusable boundary between external data sources and EIN signal plugins.

They exist to prevent each future source from inventing its own networking, credential, retry, rate-limit, response, and health-check model.

## Flow

`Polymarket / Kalshi / Reddit / HN / SEC / App Reviews`

`CredentialVault`

`ExternalSourceAdapter`

`SourceFetchResult`

`SourceNormalizer`

`RawSignal / NormalizedSignal / EvidenceItem / EntityNode / EventNode`

`SignalSourcePlugin`

`NormalizedSignal`

`IntelligencePipeline`

## Core Types

`ExternalSourceAdapter` defines the source boundary. It exposes source metadata, request policy, rate-limit policy, credential policy, fetch behavior, and health status.

`SourceRequest` is a generic request envelope with source ID, logical resource, query parameters, headers, optional body payload, timestamp, priority, cache policy, and timeout.

`SourceFetchResult` is a generic response envelope with source ID, request ID, fetch timestamp, status, raw payload or data reference, response headers, normalized metadata, optional rate-limit state, warnings, and errors.

`SourceHealthStatus` reports whether a source is healthy, degraded, unavailable, unauthorized, rate-limited, or unknown.

`SourceAdapterRegistry` is actor-backed and owns adapter registration, duplicate source ID rejection, lookup, health checks, and fetch dispatch.

## Credential Policy

`CredentialPolicy` declares what a source requires and may point to a `SecretReference`.

`SecretReference` can describe:

- provider name
- credential kind
- environment variable name
- keychain account and service
- human-readable label
- timestamps
- access policy

It does not store actual secrets. Secret resolution belongs to `CredentialVault` implementations.

## Rate Limits and Retries

`RateLimitPolicy`, `RetryPolicy`, and `RequestPolicy` are deterministic value models. They make source constraints explicit before real networking is added.

Adapters should expose these policies. `SourceFetchExecutor` enforces shared transport, signing, retry, and rate-limit behavior so each adapter does not invent its own network stack.

## Source Normalization

Adapters fetch source payloads but do not decide their final intelligence meaning. `SourceNormalizer` implementations convert `SourceFetchResult` payloads into EIN domain objects and attach quality reports.

This separation matters because real sources change schemas, omit fields, and return malformed payloads. A normalizer can reject drift in strict mode or emit partial outputs in lenient mode without spreading parser logic through every plugin.

## Current Example

`ExampleSourceAdapter` simulates a prediction-market-like payload locally. It performs no network calls and stores no credentials.

The adapter-backed example flow is:

`ExampleSourceAdapter` -> `ExampleSourceNormalizer` -> `ExampleSignalPlugin` -> `ExampleAnalysisPlugin` -> `ExampleOutputPlugin`

## Deferred Integrations

Real Polymarket, Kalshi, Reddit, Hacker News, SEC, job board, app review, customer complaint, news, and startup database integrations are intentionally deferred until the first low-risk vertical slice proves the full adapter-normalizer-plugin-pipeline-dashboard path.
