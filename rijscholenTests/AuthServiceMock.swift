import Foundation
@testable import rijscholen

final class AuthServiceMock: AuthProviding {
    var registered = false
    var loggedIn = false
    var verified = false
    var email: String?

    var shouldFail: AuthError?

    func register(email: String, password: String) async throws {
        if let e = shouldFail { throw e }
        self.email = email
        registered = true
        loggedIn = true
        verified = false
    }

    func login(email: String, password: String) async throws {
        if let e = shouldFail { throw e }
        self.email = email
        loggedIn = true
    }

    func sendEmailVerification() async throws {
        if let e = shouldFail { throw e }
    }

    func isEmailVerified() async -> Bool { verified }

    func reloadUser() async throws {
        if let e = shouldFail { throw e }
    }

    func logout() throws {
        loggedIn = false
    }

    func currentUserEmail() -> String? { email }
}
