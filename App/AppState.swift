import Foundation

enum AuthStatus: Equatable {
    case loggedOut
    case emailUnverified(email: String?)
    case ready
}

@MainActor
final class AppState: ObservableObject {
    @Published var authStatus: AuthStatus = .loggedOut
    var auth: AuthProviding

    init(auth: AuthProviding = FirebaseAuthService()) {
        self.auth = auth
        Task { await bootstrap() }
    }

    func setStatus(_ status: AuthStatus) {
        self.authStatus = status
    }

    private func bootstrap() async {
        if let email = auth.currentUserEmail() {
            do {
                try await auth.reloadUser()
                let verified = await auth.isEmailVerified()
                self.authStatus = verified ? .ready : .emailUnverified(email: email)
            } catch {
                self.authStatus = .loggedOut
            }
        } else {
            self.authStatus = .loggedOut
        }
    }
}
