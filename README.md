# Event Intelligence Network

Local-first **Swift 6** signal and opportunity intelligence engine with actor-isolated plugin registries, deterministic schema-versioned normalization, confidence-degraded opportunity scoring, and a redacted `CredentialVault` boundary — shipped with an end-to-end **Hacker News** vertical slice and SwiftUI inspection dashboard.

> **Scope & Status Disclosure:** This repository contains **96 Swift source files** and **14 test suites (117 test cases)** implementing the Swift 6 core architecture and the first live source-backed vertical slice (Hacker News). Additional sources (Polymarket, Kalshi, Reddit, SEC filings, job boards, app reviews), Apple Keychain persistence, production Sign in with Apple, and CloudKit sync are explicitly **Roadmap / Not Built**.

---

## Architecture

```mermaid
flowchart LR
    CV["CredentialVault<br/>(SecretReference -> ResolvedSecret)"] --> FE["SourceFetchExecutor<br/>(RateLimitCoordinator + RetryExecutor)"]
    FE --> SA["ExternalSourceAdapter<br/>(SourceAdapterRegistry actor)"]
    SA --> SN["SourceNormalizer<br/>(NormalizationRegistry actor<br/>strict / lenient + QualityReport)"]
    SN --> SP["SignalSourcePlugin<br/>(PluginRegistry actor)"]
    SP --> IP["IntelligencePipeline<br/>(fault-isolated 3-stage runner)"]
    IP --> AP["AnalysisPlugin<br/>(ScoreComponents + Evidence Graph)"]
    AP --> OP["OutputPlugin<br/>(HackerNewsOpportunityMapper)"]
    OP --> UI["SwiftUI Dashboard + CLI<br/>(DashboardView / HackerNewsLiveEvaluation)"]
```

### Core Engineering Guarantees

- **Swift 6 Concurrency & Actor-Isolated Registries**: `SourceAdapterRegistry`, `NormalizationRegistry`, `PluginRegistry`, `RateLimitCoordinator`, and `MockCredentialStore` are Swift `actor` types — enforcing duplicate-ID protection, metadata/permission validation, and isolated mutable state without global locks.
- **Fault-Isolated Pipeline Execution**: `IntelligencePipeline` executes `SignalSourcePlugin` -> `AnalysisPlugin` -> `OutputPlugin` in deterministic plugin-ID order, isolating per-plugin failures inside `PipelineStageResult` and preserving structured `PipelineError` diagnostics without aborting a run.
- **Schema-Versioned Normalization**: `SourceNormalizer` validates `SourceSchemaVersion` contracts with explicit **strict** (reject malformed required fields) and **lenient** (partial output + structured warnings + `NormalizationQualityReport`) modes.
- **Redacted Credential Boundary**: Adapters and plugins reference secrets via `SecretReference` only. `CredentialVault` returns a `ResolvedSecret` whose `description` and `debugDescription` are redacted; callers must access raw material inside an explicit `withSecret` closure. `PluginConfigurationStore` rejects sensitive-looking option keys before persisting local non-sensitive JSON.
- **Explainable, Confidence-Degraded Scoring**: `HackerNewsOpportunityMapper` computes transparent `HackerNewsOpportunityScoringExplanation` breakdowns (attention, commercial relevance, pain/demand, buyer intent, monetization angle, evidence quality, novelty, urgency, risk) with explicit confidence caps:
  - **`0.35`** cap when both `buyerIntent == .none` and `monetizationAngle == .none`
  - **`0.40`** cap for `.consumerCuriosity` or `.researchOnly` categories
  - **`0.45`** cap when commercial relevance `< 0.25`, pain demand `< 0.25`, buyer intent is neither `.moderate` nor `.strong`, and `monetizationAngle == .none`
- **Local-First & CloudKit-Ready Persistence**: `SwiftDataSessionStore` persists `UserSession` locally behind the `SessionStoring` protocol boundary without requiring a remote backend.

---

## Shipped Now vs. Roadmap / Not Built

| Capability | Status | Implementation Notes |
| :--- | :--- | :--- |
| Swift 6 Core Engine (Protocols, Actors, Pipeline, Scoring, Evidence Graph Models) | **Shipped Now** | `App/Sources/EventIntelligenceNetwork/Core/` & `Models/` |
| Redacted `CredentialVault`, `EnvironmentCredentialStore`, `MockCredentialStore`, `PluginSecretStore` | **Shipped Now** | `App/Sources/EventIntelligenceNetwork/Core/Credentials/` |
| `SourceFetchExecutor`, `RateLimitCoordinator`, `RetryExecutor`, `RequestSigner` | **Shipped Now** | `App/Sources/EventIntelligenceNetwork/Core/Fetch/` |
| Hacker News Vertical Slice (`HackerNewsSourceAdapter`, Normalizer, SignalPlugin, OpportunityMapper) | **Shipped Now** | Public Firebase HN API; live network only on explicit CLI run or manual `Refresh HN` |
| SwiftUI Dashboard & Plugin Management Views (`DashboardView`, `PluginListView`, `LoginView`) | **Shipped Now** | Manual refresh proof-of-concept with demo fixtures + scoring explanations |
| `HackerNewsLiveEvaluation` CLI Executable | **Shipped Now** | `App/Sources/HackerNewsLiveEvaluation/main.swift` |
| `KeychainCredentialStore` | **Stub / Not Built** | Explicit boundary stub returning unsupported until Apple Keychain integration is implemented |
| Polymarket, Kalshi, Reddit, SEC Filings, Job Boards, App Reviews Adapters | **Roadmap / Not Built** | Deferred until Hacker News opportunity quality bar is validated |
| Production Sign in with Apple & CloudKit Sync | **Roadmap / Not Built** | Local `SwiftDataSessionStore` + `AuthService` boundary in place; live SIWA/CloudKit not built |

---

## Repository Layout

```text
.
├── App/
│   ├── Package.swift                                  # swift-tools-version: 6.0 (iOS 18+ / macOS 15+)
│   ├── Sources/
│   │   ├── EventIntelligenceNetwork/
│   │   │   ├── App/                                   # AppRootView, AppSessionViewModel, AuthenticatedHomeView
│   │   │   ├── Core/
│   │   │   │   ├── Credentials/                       # CredentialVault, SecretReference, Environment/Mock/Keychain stores
│   │   │   │   ├── Fetch/                             # SourceFetchExecutor, RateLimitCoordinator, RetryExecutor
│   │   │   │   ├── Normalization/                     # SourceNormalizer, NormalizationRegistry, QualityReport
│   │   │   │   ├── Pipeline/                          # IntelligencePipeline, PipelineRunResult, stage isolation
│   │   │   │   ├── Plugins/                           # EINPlugin protocols, PluginRegistry, PluginConfigurationStore
│   │   │   │   ├── Scoring/                           # ScoreComponents & domain scoring primitives
│   │   │   │   └── Sources/                           # ExternalSourceAdapter, SourceAdapterRegistry, policies
│   │   │   ├── Features/                              # Dashboard, Login, Plugins (SwiftUI MVVM)
│   │   │   ├── Models/                                # RawSignal, NormalizedSignal, OpportunityCandidate, EvidenceGraph
│   │   │   ├── Persistence/                           # SwiftDataSessionStore, UserSession, AppModelContainer
│   │   │   └── Plugins/
│   │   │       ├── Example/                           # Deterministic reference adapter/normalizer/plugins
│   │   │       └── HackerNews/                        # First live source-backed vertical slice
│   │   ├── EventIntelligenceNetworkApp/               # SwiftUI app entry point
│   │   └── HackerNewsLiveEvaluation/                  # CLI runner for live HN scoring evaluation
│   └── Tests/
│       └── EventIntelligenceNetworkTests/             # 14 test suites / 117 test cases (XCTest + Swift Testing)
└── docs/
    ├── Architecture.md                                # Layer boundaries & actor/pipeline contracts
    ├── Decisions.md                                   # Architecture Decision Records
    ├── PRD.md
    ├── Roadmap.md
    ├── UI-Guidelines.md
    └── Features/
```

---

## Building & Running

### Prerequisites

- **macOS 15+** with **Xcode 16+** (Swift 6.0 toolchain).
  > **Note on Command Line Tools:** Full **Xcode 16+** is required to compile the SwiftUI targets because `SwiftUIMacros` (`@State`, `@Observable`, etc.) ships with Xcode rather than standalone macOS Command Line Tools.

### Run the Test Suite (Offline, Deterministic)

All tests inject deterministic fixtures, fixed timestamps, and mock transports — zero live network calls are made during tests.

```bash
cd App
swift test
```

Test coverage on disk spans **14 test suites (117 test cases)** across:
- `CredentialVaultTests` (11), `PluginSecretStoreTests` (5), `PluginRegistryTests` (6)
- `SourceAdapterTests` (11), `SourceFetchExecutorTests` (13), `SourceNormalizationTests` (14)
- `IntelligencePipelineTests` (6), `ScoringAndEvidenceModelTests` (3), `ExamplePluginTests` (2)
- `HackerNewsVerticalSliceTests` (10), `HackerNewsLiveEvaluationTests` (23)
- `DashboardViewModelTests` (8), `LoginViewModelTests` (2), `SwiftDataSessionStoreTests` (3)

### Run Live Hacker News Evaluation CLI

Fetches top stories from the public Hacker News Firebase API, runs normalization and `HackerNewsOpportunityMapper`, and prints ranked scoring explanations:

```bash
cd App
swift run HackerNewsLiveEvaluation
```

### Run the SwiftUI App

Open `App/Package.swift` in **Xcode 16+**, select the `EventIntelligenceNetworkApp` scheme (macOS 15+ or iOS 18+ Simulator), and press **Run**. The dashboard loads with deterministic demo candidates and only fetches live Hacker News stories when you explicitly trigger **Refresh HN**.

---

## Documentation

- [docs/Architecture.md](docs/Architecture.md) — Plugin, adapter, normalizer, vault, and pipeline architecture
- [docs/Decisions.md](docs/Decisions.md) — Architectural decisions and security boundaries
- [docs/Roadmap.md](docs/Roadmap.md) — Milestone progression
