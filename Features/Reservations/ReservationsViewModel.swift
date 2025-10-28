import Foundation

@MainActor
final class ReservationsViewModel: ObservableObject {
    @Published var items: [String] = [
        "Rijles • Ma 13:00",
        "Tussentijdse Toets • Wo 09:30"
    ]

    private let appState: AppState
    private let auth: AuthProviding

    init(appState: AppState, auth: AuthProviding? = nil) {
        self.appState = appState
        self.auth = auth ?? appState.auth
    }

    func addReservation() {
        items.append("Rijles • \(Date().formatted(date: .abbreviated, time: .shortened))")
    }

    func logout() {
        do { try auth.logout(); appState.setStatus(.loggedOut) }
        catch { /* Optioneel: fout tonen */ }
    }
}
