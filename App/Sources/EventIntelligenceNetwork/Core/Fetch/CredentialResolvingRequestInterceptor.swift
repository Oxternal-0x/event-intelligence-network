import Foundation

public struct CredentialResolvingRequestInterceptor: Sendable {
    private let requestSigner: any RequestSigner
    private let signingModeResolver: @Sendable (CredentialPolicy) -> RequestSigningMode

    public init(
        requestSigner: any RequestSigner = DefaultRequestSigner(),
        signingModeResolver: @escaping @Sendable (CredentialPolicy) -> RequestSigningMode = { RequestSigningMode.defaultMode(for: $0) }
    ) {
        self.requestSigner = requestSigner
        self.signingModeResolver = signingModeResolver
    }

    public func applyCredentials(
        to request: HTTPRequest,
        metadata: SourceMetadata,
        credentialPolicy: CredentialPolicy,
        context: FetchExecutionContext
    ) async -> Result<HTTPRequest, FetchError> {
        let mode = signingModeResolver(credentialPolicy)

        if case .unsupported(let reason) = mode {
            return .failure(.unsupported(sourceID: metadata.id, reason: reason))
        }

        guard credentialPolicy.requirement != .none else {
            do {
                return .success(try requestSigner.sign(request, credential: nil, mode: .none, sourceID: metadata.id))
            } catch let error as FetchError {
                return .failure(error)
            } catch {
                return .failure(.signingFailed(sourceID: metadata.id, reason: "Request signing failed."))
            }
        }

        guard let reference = credentialPolicy.secretReference else {
            return .failure(.credentialResolutionFailed(
                sourceID: metadata.id,
                status: .missing,
                reason: "Credential policy requires a secret reference."
            ))
        }

        guard reference.accessPolicy.allows(
            sourceID: metadata.id,
            pluginID: nil,
            at: context.now(),
            userApproved: context.userApprovedCredentialAccess
        ) else {
            return .failure(.credentialResolutionFailed(
                sourceID: metadata.id,
                status: .denied,
                reason: "Credential access policy denied the request."
            ))
        }

        guard let credentialVault = context.credentialVault else {
            return .failure(.credentialResolutionFailed(
                sourceID: metadata.id,
                status: .missing,
                reason: "Credential vault is unavailable."
            ))
        }

        let resolution = await credentialVault.resolve(reference)
        guard resolution.isResolved, let secret = resolution.secret else {
            return .failure(.credentialResolutionFailed(
                sourceID: metadata.id,
                status: resolution.status,
                reason: resolution.error?.localizedDescription ?? "Credential resolution failed."
            ))
        }

        do {
            return .success(try requestSigner.sign(request, credential: secret, mode: mode, sourceID: metadata.id))
        } catch let error as FetchError {
            return .failure(error)
        } catch {
            return .failure(.signingFailed(sourceID: metadata.id, reason: "Request signing failed."))
        }
    }
}
