import Foundation

public protocol AuthProviding {
    func register(email: String, password: String) async throws
    func login(email: String, password: String) async throws
    func sendEmailVerification() async throws
    func isEmailVerified() async -> Bool
    func reloadUser() async throws
    func logout() throws
    func currentUserEmail() -> String?
}
