import SwiftUI
import FirebaseCore

@main
struct RijschoolApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var reservationsViewModel = ReservationsViewModel()

    init() {
        // Controleer of GoogleService-Info.plist aanwezig is
        if Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") == nil {
            #if DEBUG
            print("⚠️ [DEBUG] GoogleService-Info.plist ontbreekt. Voeg deze toe voor Firebase.")
            #endif
        }

        // Zorg dat Firebase vóór alles wordt geïnitialiseerd
        FirebaseApp.configure()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appState)
                .environmentObject(reservationsViewModel)
        }
    }
}

private struct RootView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var reservationsViewModel: ReservationsViewModel

    var body: some View {
        NavigationStack {
            switch appState.authStatus {
            case .loggedOut:
                LoginView(viewModel: .init(appState: appState))

            case .emailUnverified(let email):
                VerifyEmailView(
                    viewModel: .init(appState: appState),
                    emailOverride: email
                )

            case .ready:
                if appState.userRole == .admin {
                    AdminDashboardView()
                } else {
                    ReservationsView(viewModel: reservationsViewModel)
                }
            }
        }
    }
}
