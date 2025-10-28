import Foundation
import Combine
import FirebaseAuth
import FirebaseFirestore

enum AuthStatus: Equatable {
    case loggedOut
    case emailUnverified(email: String?)
    case ready
}

enum UserRole {
    case admin
    case student
}

@MainActor
final class AppState: ObservableObject {
    @Published var authStatus: AuthStatus = .loggedOut
    @Published var userRole: UserRole?
    @Published var currentUserEmail: String?

    var auth: AuthProviding
    private let db = Firestore.firestore()

    init(auth: AuthProviding = FirebaseAuthService()) {
        self.auth = auth
        Task { await bootstrap() }
    }

    func setStatus(_ status: AuthStatus) {
        self.authStatus = status
    }

    // MARK: - Centrale logout
    func logout() async throws {
        do {
            try auth.logout()
        } catch {
            throw error
        }
        clearSession()
        NotificationCenter.default.post(name: .didLogout, object: nil)
    }

    // MARK: - Session reset
    private func clearSession() {
        self.authStatus = .loggedOut
        self.userRole = nil
        self.currentUserEmail = nil
    }

    // MARK: - Bootstrap
    private func bootstrap() async {
        if let email = auth.currentUserEmail() {
            do {
                try await auth.reloadUser()
                let verified = await auth.isEmailVerified()
                self.authStatus = verified ? .ready : .emailUnverified(email: email)
                if verified {
                    self.currentUserEmail = email
                    await fetchUserRole()
                }
            } catch {
                self.authStatus = .loggedOut
            }
        } else {
            self.authStatus = .loggedOut
        }
    }

    // MARK: - Roles
    func fetchUserRole() async {
        guard let user = Auth.auth().currentUser else {
            print("⚠️ Geen ingelogde gebruiker gevonden")
            return
        }

        let path = "users/\(user.uid)"
        print("🔎 Rol ophalen voor UID: \(user.uid) — pad: \(path)")

        do {
            let ref = db.collection("users").document(user.uid)
            let doc = try await ref.getDocument()

            guard doc.exists else {
                print("❌ Document bestaat niet op pad: \(path). Maak in Firestore een document aan met precies deze ID (UID) en veld role = \"admin\" of \"student\".")
                self.userRole = .student
                return
            }

            if let data = doc.data() {
                print("📄 Data gevonden op \(path): \(data)")
                if let roleStringRaw = data["role"] as? String {
                    let roleString = roleStringRaw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                    switch roleString {
                    case "admin":
                        self.userRole = .admin
                    default:
                        self.userRole = .student
                    }
                    print("✅ Gebruikersrol geladen: '\(roleStringRaw)' → '\(roleString)' → \(String(describing: self.userRole))")
                } else {
                    print("⚠️ Veld 'role' ontbreekt in \(path); standaard = student")
                    self.userRole = .student
                }
            } else {
                print("⚠️ Geen data in document \(path); standaard = student")
                self.userRole = .student
            }
        } catch {
            print("❌ Fout bij ophalen gebruikersrol voor \(path): \(error.localizedDescription)")
        }
    }
}

// MARK: - Logout notificatie
extension Notification.Name {
    static let didLogout = Notification.Name("AppState.didLogout")
}
