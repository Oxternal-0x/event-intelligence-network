# Hacker News Vertical Slice

The Hacker News slice is the first source-backed EIN workflow:

`Hacker News Firebase API shape` -> `HackerNewsSourceAdapter` -> `HackerNewsSourceNormalizer` -> `HackerNewsSignalPlugin` -> `HackerNewsOpportunityMapper` -> `DashboardView` / `OpportunityCardView`

## Scope

- Fetches `/v0/topstories.json`.
- Fetches `/v0/item/{id}.json` for up to five story IDs.
- Models only the fields needed for signal extraction: id, title, url, by, score, time, descendants, and type.
- Requires no credentials.
- Adds no persistence, accounts, background refresh, or external package dependencies.
- Keeps live network optional. Tests inject `MockHTTPTransport` through `DefaultSourceFetchExecutor`.

## Normalization

`HackerNewsSourceNormalizer` maps each story into:

- `RawSignal` with the story title/content, HN metadata, source URL, score, comments, and timestamp.
- `NormalizedSignal` with source label, category, tags, confidence, evidence, and basic entity extraction.
- `EvidenceItem` using the external URL when available, otherwise the Hacker News discussion URL.
- `NormalizationQualityReport` with missing-title and missing-URL warnings preserved.

Missing titles become `Untitled Hacker News story #id`. Missing URLs fall back to the HN discussion URL so dashboard rendering remains safe.

## Opportunity Mapping

`HackerNewsOpportunityMapper` is deterministic and separates Hacker News attention from EIN opportunity quality. It computes explainable components before producing final confidence:

- `attentionScore`: HN score and comment volume.
- `commercialRelevanceScore`: commercial/product terms such as API, SDK, CLI, GitHub, framework, database, cloud, security, billing, support, data pipeline, AI agent, LLM, GPT/Claude/Opus model-family terms, open source, enterprise, startup, pricing, latency, migration, and integration.
- `painDemandScore`: pain terms such as problem, frustrating, slow, expensive, broken, failed, outage, blocked, alternative to, migrating from, replacing, cannot, limitation, issue, bug, pricing, cost, and vendor lock-in.
- `commercialCategory`: deterministic category classification across developer tooling, AI/model infrastructure, open-source commercialization, enterprise workflow, security/compliance, cloud infrastructure, data infrastructure, payments/billing, customer support, productivity automation, consumer curiosity, research-only, and unknown.
- `buyerIntent` and `buyerIntentScore`: strong, moderate, weak, or none based on migration, pricing, cost, security, integration, API, SDK, database, cloud, launch, Show HN, open source, tool, framework, model, workflow, and automation signals.
- `monetizationAngle` and `monetizationAngleScore`: hosted alternative, integration guide, competitive monitoring, implementation service, paid report, API wrapper, migration tool, compliance brief, developer education, or none.
- `evidenceQualityScore`: external URL, title quality, and visible HN engagement.
- `noveltyScore`: launch/showcase/open-source/model signals plus recency.
- `urgencyScore`: comment pressure, attention, and recency.
- `riskScore`: pain terms, comment pressure, and failure/outage language.
- `finalConfidenceScore`: weighted blend of attention, relevance, pain, buyer intent, monetization angle, evidence quality, novelty, urgency, and risk.

HN popularity alone is not treated as commercial opportunity. Confidence is capped at 35% when buyer intent and monetization are absent, at 40% for consumer-curiosity or research-only posts, and at 45% for weak commercial/pain signals unless buyer intent is moderate or strong. Clear monetization plus good evidence can score above 60%.

Generated theses now include the commercial category, buyer-intent strength, monetization angle, why the signal matters, what weakens the opportunity, and the evidence reference. Term extraction uses token/phrase boundaries, so `how` does not match inside `Show HN`.

## Dashboard

`DashboardView` starts with demo HN opportunity candidates and exposes a manual `Refresh HN` action. The refresh path is user-triggered only: it fetches up to five live HN stories through the existing adapter, normalizes them, maps them into opportunity candidates, and displays the resulting cards. There is no persistence, automatic loading, polling, scheduling, credentials, or background refresh.

`DashboardViewModel` owns loading, error, demo, and manual refresh state so SwiftUI views stay focused on rendering. Tests inject fixture refresh closures; the default refresh closure is the only path that reaches live HN.

`OpportunityCardView` shows title, generated thesis, confidence, commercial category, buyer intent, monetization angle, urgency, risk, source title/link, evidence count, matched relevance terms, matched pain terms, confidence cap status, and short quality notes. This makes the scoring explanation inspectable inside the app without adding a ranking UI or persistence layer.

## Test Boundary

`HackerNewsVerticalSliceTests` covers decoding, mock fetches, max-five limiting, normalization, missing fields, scoring, plugin fixture execution, full mock-transport vertical flow, and dashboard compile coverage. `DashboardViewModelTests` covers empty/demo state, fixture refresh success, failure handling, card-facing scoring fields, matched terms, confidence caps, and the fact that refresh does not run until user action. No test calls the real network.

## Live Evaluation

Manual live inspection is available through a separate SwiftPM executable target. It is not called by tests. The app can also call live HN only when the user presses `Refresh HN` on the dashboard.

Run from the package root:

```sh
swift run --scratch-path /private/tmp/ein-swiftpm-build-canonical HackerNewsLiveEvaluation
```

The runner fetches up to five live HN top stories, normalizes them, maps them into `OpportunityCandidate` values, and prints a readable summary with source title, HN score, comments, commercial category, buyer intent, monetization angle, component scores, matched commercial terms, matched pain terms, confidence cap status, urgency, risk, evidence count, quality notes, and generated thesis.
