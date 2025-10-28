import SwiftUI
import FirebaseCore

@main
struct RijschoolApp: App {
    @StateObject private var appState = AppState()

    init() {
        // Configure Firebase only if plist exists, warn in debug if missing
        if Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") == nil {
            #if DEBUG
            assertionFailure("GoogleService-Info.plist ontbreekt. Voeg deze toe voor Firebase.")
            print("⚠️ [DEBUG] GoogleService-Info.plist ontbreekt. Firebase werkt niet zonder deze file.")
            #endif
        }
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appState)
        }
    }
}

private struct RootView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        NavigationStack {
            switch appState.authStatus {
            case .loggedOut:
                LoginView(viewModel: .init(appState: appState))
            case .emailUnverified(let email):
                VerifyEmailView(viewModel: .init(appState: appState), emailOverride: email)
            case .ready:
                ReservationsView(viewModel: .init(appState: appState))
            }
        }
    }
}
