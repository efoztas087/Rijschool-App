import Foundation
import Combine

@MainActor
final class VerifyEmailViewModel: ObservableObject {
    enum State: Equatable { case idle, sending, checking, error(String), info(String) }

    @Published var state: State = .idle
    @Published var emailText: String = ""
    @Published var resendDisabled = false
    @Published var resendCountdown = 0

    private let appState: AppState
    private let auth: AuthProviding
    private let throttler = Throttler(seconds: 60)
    private var timer: Timer?

    init(appState: AppState, auth: AuthProviding? = nil) {
        self.appState = appState
        self.auth = auth ?? appState.auth
        self.emailText = self.auth.currentUserEmail() ?? "onbekend"
    }

    func reloadAndCheck() async {
        state = .checking
        do {
            try await auth.reloadUser()
            if await auth.isEmailVerified() {
                appState.setStatus(.ready)
                state = .idle
            } else {
                state = .info("Nog niet geverifieerd. Controleer ook je spam.")
            }
        } catch {
            state = .error((error as? AuthError)?.localizedDescription ?? "Er is iets misgegaan.")
        }
    }

    func resend() async {
        guard throttler.canFire() else {
            let s = throttler.remaining()
            state = .info("Je kunt over \(s)s opnieuw verzenden.")
            return
        }
        state = .sending
        do {
            try await auth.sendEmailVerification()
            throttler.markFired()
            startCountdown()
            state = .info("Verificatiemail opnieuw verzonden. Controleer je inbox.")
        } catch {
            state = .error((error as? AuthError)?.localizedDescription ?? "Kon verificatiemail niet verzenden.")
        }
    }

    func logout() {
        do { try auth.logout(); appState.setStatus(.loggedOut) }
        catch { state = .error((error as? AuthError)?.localizedDescription ?? "Uitloggen mislukt.") }
    }

    private func startCountdown() {
        resendDisabled = true
        resendCountdown = throttler.remaining()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] t in
            guard let self else { return }
            let remain = self.throttler.remaining()
            Task { @MainActor in
                self.resendCountdown = remain
                if remain <= 0 {
                    self.resendDisabled = false
                    t.invalidate()
                }
            }
        }
    }
}
