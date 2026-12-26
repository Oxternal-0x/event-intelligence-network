import SwiftUI

public struct LoginView: View {
    @State private var viewModel: LoginViewModel

    public init(viewModel: LoginViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    public var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 28) {
                Spacer(minLength: 24)

                VStack(alignment: .leading, spacing: 10) {
                    Text("Event Intelligence Network")
                        .font(.largeTitle)
                        .fontWeight(.semibold)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("Sign in to restore your private session and continue tracking event signals.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Button(action: viewModel.signInTapped) {
                        Label("Continue with Apple", systemImage: "apple.logo")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(viewModel.isSignInDisabled)
                    .accessibilityIdentifier("login.signInButton")

                    if viewModel.state.isAuthenticating {
                        ProgressView("Signing in...")
                            .accessibilityIdentifier("login.progress")
                    }

                    if let errorMessage = viewModel.errorMessage {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundStyle(.red)
                            .accessibilityIdentifier("login.errorMessage")
                    }
                }

                Spacer(minLength: 24)
            }
            .padding(24)
            .navigationTitle("Sign In")
        }
    }
}
