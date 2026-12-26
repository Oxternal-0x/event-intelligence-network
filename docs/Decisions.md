# Decisions

## Canonical root

Use the repository root as the canonical project root. The Swift package lives under `App/`.

Legacy pre-migration roots are deprecated and should not receive new feature work.

## Actor-backed registries and stores

`SourceAdapterRegistry` and `PluginRegistry` are actors so registration, lookup, fetch/execution dispatch, configuration, enabled state, and run status remain isolated without global mutable state.

`MockCredentialStore` is also an actor so test credentials can be mutated safely under Swift concurrency.

`PluginRegistry` validates metadata at registration, rejects duplicate plugin IDs, exposes type-specific retrieval, and enforces declared permissions before plugin execution.

`SourceAdapterRegistry` validates source metadata, rejects duplicate source IDs, lists adapter metadata, retrieves adapters by source ID, checks health, and runs fetch requests.

`NormalizationRegistry` validates source normalizer registration, rejects duplicate source IDs unless replacement is explicit, lists supported schema versions, retrieves normalizers by source ID, and runs deterministic normalization.

## Credential vault abstraction

Secrets are represented by `SecretReference`, not raw strings. A reference can describe a provider, credential kind, environment variable name, keychain account/service, label, timestamps, and access policy without containing the secret itself.

`ResolvedSecret` wraps resolved values and redacts string/debug descriptions. Code that genuinely needs the value must use an explicit `withSecret` closure.

`EnvironmentCredentialStore` supports local development without a `.env` parser or committed credentials.

`KeychainCredentialStore` exists as a future boundary and intentionally returns unsupported until a real Keychain implementation is built.

`PluginSecretStore` is kept only as a plugin-scoped convenience wrapper around `WritableCredentialVault`. It is not a second secret system. Plugin code gets plugin-oriented save/load/delete APIs while the Credential Vault remains the real resolution and storage boundary.

## Source adapter layer

Source adapters are separate from plugins. Adapters standardize external source access; signal plugins convert source fetch results into intelligence models.

This avoids API chaos by centralizing request policy, credential policy, rate-limit policy, retry policy, fetch envelopes, source health, and source error normalization before real integrations are added.

## Source normalization layer

Source normalizers are separate from adapters and plugins. Adapters fetch payloads; normalizers parse payloads into EIN domain models; plugins orchestrate those outputs into the intelligence pipeline.

The normalizer boundary prevents every plugin from hand-parsing source-specific JSON, HTML, CSV, or API envelopes differently. It also gives each source explicit schema versions, quality reports, strict/lenient behavior, and structured normalization errors.

## Pipeline orchestration layer

`IntelligencePipeline` is separate from `PluginRegistry`. The registry manages plugin state and individual plugin execution. The pipeline manages stage order, failure isolation, aggregate outputs, and structured run results.

The repeatable flow is:

`CredentialVault` -> `SourceFetchExecutor` -> `ExternalSourceAdapter` -> `SourceFetchResult` -> `SourceNormalizer` -> `SignalSourcePlugin` -> `NormalizedSignal` -> `AnalysisPlugin` -> `AnalyzedSignal` -> `OutputPlugin` -> `OpportunityCandidate`

## Protocol-first boundaries

The system uses Swift protocols instead of inheritance. This keeps credential stores, adapters, source plugins, analysis plugins, and output plugins independently testable and allows future modules to ship as internal packages.

## Local-first execution

The implementation does not require a backend, network access, or external dependencies. CloudKit, Supabase, local databases, source-specific networking, Keychain storage, or LLM providers can be added behind context/configuration boundaries later.

Plugin configuration persists locally as non-sensitive JSON. Secrets never belong in `PluginConfiguration`; sensitive-looking option keys are rejected during Codable encode/decode and before the JSON store writes snapshots.

## Credential modeling without committed secrets

`CredentialPolicy` declares required credential kind and may carry a `SecretReference`. API keys, OAuth tokens, user sessions, wallet/private keys, and future signing material must resolve through a credential vault.

Never commit API keys, bearer tokens, OAuth refresh/access tokens, wallet/private keys, seed phrases, database passwords, service-role keys, session tokens, private API endpoints, or `.env` files.

## Deterministic tests

Pipeline, adapter, fetch, credential, and normalization tests use fixed IDs, fixed timestamps, deterministic fixture plugin IDs, stable output IDs, injected environment dictionaries, and local-only simulated payloads. This protects the architecture before real external APIs introduce nondeterministic network behavior.

## Evidence before graph database

The project has lightweight evidence graph domain models, but no graph database dependency. This avoids premature infrastructure while preserving a path to evidence-backed paid reports and ranking products.

## First vertical slice

Use Hacker News as the first low-risk source-backed slice before prediction-market integrations. It exercises the existing fetch executor, source adapter, normalizer, signal plugin, opportunity mapper, and SwiftUI dashboard without credentials, persistence, background refresh, or new dependencies.

The dashboard may call live Hacker News only from explicit user action. Manual refresh is intentionally not persistence, scheduling, polling, account management, or a new ingestion architecture.

The next decision is qualitative, not architectural: judge whether the HN slice surfaces commercially useful opportunities before adding another source.
