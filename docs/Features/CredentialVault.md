# Credential Vault

The Credential Vault layer lets adapters request credentials without storing raw secrets in plugins, adapters, docs, or tests.

## Why References

`SecretReference` represents a credential by metadata:

- stable ID
- provider name
- credential kind
- environment variable name
- keychain account and service
- label
- created and last-used timestamps
- access policy

The reference does not contain the secret value. This keeps source adapters and plugins safe to inspect, test, and commit.

## Resolution

`CredentialVault` exposes:

```swift
func resolve(_ reference: SecretReference) async -> CredentialResolutionResult
func contains(_ reference: SecretReference) async -> Bool
```

`WritableCredentialVault` extends that boundary for stores that can persist or remove secrets:

```swift
func store(_ secret: ResolvedSecret, for reference: SecretReference) async -> CredentialMutationResult
func delete(_ reference: SecretReference) async -> CredentialMutationResult
```

Resolution can return resolved, missing, unauthorized, expired, unsupported, denied, or failed. Mutation can return stored, deleted, unsupported, or failed.

Resolved values are wrapped in `ResolvedSecret`. Its string and debug descriptions are redacted. Code that genuinely needs the value must enter an explicit `withSecret` closure.

## Stores

`EnvironmentCredentialStore` supports local development by reading a named environment variable from an injected environment dictionary or `ProcessInfo.processInfo.environment`.

`MockCredentialStore` is actor-backed and supports deterministic tests for resolved, missing, denied, expired, unsupported, stored, and deleted credentials.

`PluginSecretStore` is a plugin-scoped convenience wrapper over a writable credential vault. It creates plugin-scoped `SecretReference` values and never stores raw secrets in plugin configuration JSON.

`KeychainCredentialStore` is a future production boundary. It currently returns unsupported until a real Keychain implementation is added.

## Access Policy

`CredentialAccessPolicy` models:

- allowed source IDs
- allowed plugin IDs
- user approval requirement
- background access
- read-only behavior
- expiration

It is intentionally lightweight. Enforcement should become stricter when real credential stores and request execution are implemented.

## Never Commit

Do not commit:

- API keys
- bearer tokens
- OAuth access or refresh tokens
- session tokens
- wallet/private keys
- seed phrases
- database passwords
- service-role keys
- private API endpoints
- `.env` files

## API Readiness

This layer prepares EIN for Polymarket, Kalshi, Reddit, SEC, app review, job board, news, and startup database APIs by giving every adapter the same credential boundary.

Real integrations should wait for the shared source fetch executor so credential resolution, request signing, retries, and rate-limit enforcement are handled in one path.
