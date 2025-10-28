import Foundation
import FirebaseAuth

enum AuthErrorMapper {
    static func map(_ error: Error) -> AuthError {
        let ns = error as NSError
        if ns.domain == AuthErrorDomain, let code = AuthErrorCode(rawValue: ns.code) {
            switch code {
            case .emailAlreadyInUse: return .emailAlreadyInUse
            case .invalidEmail: return .invalidEmail
            case .weakPassword: return .weakPassword
            case .wrongPassword, .userNotFound: return .wrongCredentials
            case .networkError: return .network
            case .tooManyRequests: return .tooManyRequests
            default: return .unknown
            }
        }
        return .unknown
    }
}
