import Foundation
import Combine

@MainActor
final class LoginViewModel: ObservableObject {
    enum State: Equatable { case idle, loading, error(String) }

    @Published var email: String = ""
    @Published var password: String = ""
    @Published var state: State = .idle
    @Published var canSubmit: Bool = false

    let appState: AppState
    private let auth: AuthProviding

    init(appState: AppState, auth: AuthProviding? = nil) {
        self.appState = appState
        self.auth = auth ?? appState.auth
    }

    func onChange() {
        canSubmit = Validators.isValidEmail(email) && Validators.isValidPassword(password)
    }

    func loginTapped() async {
        guard canSubmit else {
            state = .error("Vul een geldig e-mailadres en een sterk wachtwoord in.")
            return
        }
        state = .loading
        do {
            try await auth.login(email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                                 password: password)
            try await auth.reloadUser()
            let verified = await auth.isEmailVerified()
            if verified {
                // Belangrijk: zet e-mail en haal rol op vóórdat de UI beslist
                await MainActor.run {
                    self.appState.currentUserEmail = self.auth.currentUserEmail()
                }
                await appState.fetchUserRole()
                appState.setStatus(.ready)
                state = .idle
            } else {
                appState.setStatus(.emailUnverified(email: auth.currentUserEmail()))
                state = .idle
            }
        } catch {
            let msg = (error as? AuthError)?.localizedDescription ?? "Er is iets misgegaan. Probeer het later nog eens."
            state = .error(msg)
        }
    }
}
