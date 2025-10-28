import SwiftUI
import Combine

struct AdminDashboardView: View {
    @EnvironmentObject var appState: AppState

    @State private var showLogoutConfirm = false
    @State private var selectedTab: Tab = .planning

    enum Tab: Hashable {
        case planning
        case appointments
        case availability
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            // 1) Planning (bullet calendar + dagplanning)
            PlanningView()
                .tabItem {
                    Image(systemName: "calendar")
                    Text("Planning")
                }
                .tag(Tab.planning)

            // 2) Afspraken (pending lijst)
            AdminAppointmentsView()
                .tabItem {
                    Image(systemName: "checklist")
                    Text("Afspraken")
                }
                .tag(Tab.appointments)

            // 3) Tijden (weekbeschikbaarheid)
            AdminAvailabilityView()
                .tabItem {
                    Image(systemName: "clock")
                    Text("Tijden")
                }
                .tag(Tab.availability)
        }
        .overlay(alignment: .topTrailing) {
            // Uitlogknop rechtsboven
            Button {
                showLogoutConfirm = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "rectangle.portrait.and.arrow.right")
                    Text("Uitloggen").font(.subheadline.bold())
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 12)
                .background(Color.black.opacity(0.9))
                .foregroundColor(.white)
                .cornerRadius(10)
                .padding(.trailing, 12)
                .padding(.top, 10)
            }
            .accessibilityLabel("Uitloggen")
        }
        .confirmationDialog("Weet je zeker dat je wilt uitloggen?",
                            isPresented: $showLogoutConfirm,
                            titleVisibility: .visible) {
            Button("Uitloggen", role: .destructive) {
                Task { await performLogout() }
            }
            Button("Annuleren", role: .cancel) { }
        }
    }

    // MARK: - Actions
    private func performLogout() async {
        do {
            try await appState.logout()
        } catch {
            // Eventueel een toast/alert tonen; hier houden we het simpel.
            print("❌ Uitloggen mislukt: \(error.localizedDescription)")
        }
    }

    private func logoutThroughAppState() async throws {
        // We voegen zo meteen in AppState:
        // func logout() async throws { try auth.logout(); clearSession(); post .didLogout }
        // Tot die tijd: fallback (niet aanbevolen, maar laat de flow zien).
        // Verwijder deze fallback zodra AppState.logout() bestaat en vervang door:
        // try await appState.logout()
        do {
            // Tijdelijke fallback op bestaande service:
            try appState.auth.logout()
            await MainActor.run {
                appState.authStatus = .loggedOut
                appState.userRole = nil
                appState.currentUserEmail = nil
            }
        } catch {
            throw error
        }
    }
}
