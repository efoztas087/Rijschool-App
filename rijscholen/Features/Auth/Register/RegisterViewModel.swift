import Foundation
import FirebaseAuth
import FirebaseFirestore
import Combine

@MainActor
final class RegisterViewModel: ObservableObject {
    enum State: Equatable { case idle, loading, error(String), success }
    
    @Published var firstName = ""
    @Published var lastName = ""
    @Published var address = ""
    @Published var email = ""
    @Published var password = ""
    @Published var role: String = "student"
    @Published var canSubmit = false
    @Published var state: State = .idle
    
    private let appState: AppState
    private let auth: AuthProviding
    
    init(appState: AppState, auth: AuthProviding? = nil) {
        self.appState = appState
        self.auth = auth ?? appState.auth
    }
    
    func onChange() {
        canSubmit =
        !firstName.trimmingCharacters(in: .whitespaces).isEmpty &&
        !lastName.trimmingCharacters(in: .whitespaces).isEmpty &&
        !address.trimmingCharacters(in: .whitespaces).isEmpty &&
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
            // 1️⃣ Gebruiker aanmaken met e-mail en wachtwoord
            try await auth.register(
                email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                password: password
            )
            
            // 2️⃣ Nu dat de gebruiker bestaat, Firestore-data opslaan
            let db = Firestore.firestore()
            if let userID = Auth.auth().currentUser?.uid {
                try await db.collection("users").document(userID).setData([
                    "firstName": firstName,
                    "lastName": lastName,
                    "address": address,
                    "email": email.trimmingCharacters(in: .whitespacesAndNewlines),
                    "role": role,
                    "createdAt": Timestamp(date: Date())
                ])
            }
        
            // 3️⃣ Status bijwerken
            appState.setStatus(.emailUnverified(email: email))
            state = .success
            
        } catch {
            let msg = (error as? AuthError)?.localizedDescription
            ?? "Er is iets misgegaan. Probeer het later nog eens."
            state = .error(msg)
        }
    }
    /// Haalt de gebruikersrol op uit Firestore om te bepalen welk kanaal (student of instructeur) getoond moet worden na inloggen.
    func fetchUserRole() async {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        do {
            let doc = try await Firestore.firestore().collection("users").document(uid).getDocument()
            if let data = doc.data(), let fetchedRole = data["role"] as? String {
                await MainActor.run {
                    self.role = fetchedRole
                }
            }
        } catch {
            print("❌ Fout bij ophalen van rol: \(error.localizedDescription)")
        }
    }
}
