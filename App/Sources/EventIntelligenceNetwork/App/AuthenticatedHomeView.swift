import SwiftUI

struct AuthenticatedHomeView: View {
    let session: AuthenticatedSession
    let signOut: () -> Void

    var body: some View {
        NavigationStack {
            DashboardView()
                .navigationTitle("Event Intelligence")
                .toolbar {
                    ToolbarItem(placement: .automatic) {
                        Button(role: .destructive, action: signOut) {
                            Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                        }
                        .accessibilityIdentifier("app.signOutButton")
                    }
                }
        }
    }
}
