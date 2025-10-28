import Foundation
import FirebaseAuth


struct FirebaseAuthService: AuthProviding {
    func register(email: String, password: String) async throws {
        do {
            let result = try await Auth.auth().createUser(withEmail: email, password: password)
            try await result.user.sendEmailVerification()
        } catch {
            throw AuthErrorMapper.map(error)
        }
    }

    func login(email: String, password: String) async throws {
        do {
            _ = try await Auth.auth().signIn(withEmail: email, password: password)
        } catch {
            throw AuthErrorMapper.map(error)
        }
    }

    func sendEmailVerification() async throws {
        guard let user = Auth.auth().currentUser else { throw AuthError.unauthenticated }
        do {
            try await user.sendEmailVerification()
        } catch {
            throw AuthErrorMapper.map(error)
        }
    }

    func isEmailVerified() async -> Bool {
        guard let user = Auth.auth().currentUser else { return false }
        do {
            try await user.reload()
        } catch {
            return user.isEmailVerified // return last known state
        }
        return user.isEmailVerified
    }

    func reloadUser() async throws {
        guard let user = Auth.auth().currentUser else { throw AuthError.unauthenticated }
        try await user.reload()
    }

    func logout() throws {
        do { try Auth.auth().signOut() } catch {
            throw AuthErrorMapper.map(error)
        }
    }

    func currentUserEmail() -> String? {
        Auth.auth().currentUser?.email
    }
}

enum AuthError: LocalizedError, Equatable {
    case emailAlreadyInUse
    case invalidEmail
    case weakPassword
    case wrongCredentials
    case network
    case tooManyRequests
    case unauthenticated
    case unknown

    var errorDescription: String? {
        switch self {
        case .emailAlreadyInUse: return "Dit e-mailadres is al in gebruik."
        case .invalidEmail:      return "Dit e-mailadres is ongeldig."
        case .weakPassword:      return "Kies een sterker wachtwoord (minimaal 8 tekens en 1 cijfer)."
        case .wrongCredentials:  return "Onjuiste inloggegevens."
        case .network:           return "Netwerkfout. Controleer je verbinding."
        case .tooManyRequests:   return "Te veel pogingen. Probeer het later opnieuw."
        case .unauthenticated:   return "Je bent niet ingelogd."
        case .unknown:           return "Er is iets misgegaan. Probeer het later nog eens."
        }
    }
}
