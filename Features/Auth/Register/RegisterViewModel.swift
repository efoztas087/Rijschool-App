import Foundation

@MainActor
final class RegisterViewModel: ObservableObject {
    enum State: Equatable { case idle, loading, error(String), success }

    @Published var firstName = ""
    @Published var lastName = ""
    @Published var email = ""
    @Published var password = ""
    @Published var canSubmit = false
    @Published var state: State = .idle

    private let appState: AppState
    private let auth: AuthProviding

    init(appState: AppState, auth: AuthProviding? = nil) {
        self.appState = appState
        self.auth = auth ?? appState.auth
    }

    func onChange() {
        canSubmit = !firstName.trimmingCharacters(in: .whitespaces).isEmpty &&
                    Validators.isValidEmail(email) &&
                    Validators.isValidPassword(password)
    }

    func registerTapped() async {
        guard canSubmit else {
            state = .error("Controleer je invoer.")
            return
        }
        state = .loading
        do {
            try await auth.register(email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                                    password: password)
            appState.setStatus(.emailUnverified(email: email))
            state = .success
        } catch {
            let msg = (error as? AuthError)?.localizedDescription ?? "Er is iets misgegaan. Probeer het later nog eens."
            state = .error(msg)
        }
    }
}
