import XCTest
@testable import rijscholen

final class AuthServiceTests: XCTestCase {
    func testErrorDescriptions() {
        XCTAssertEqual(AuthError.emailAlreadyInUse.localizedDescription, "Dit e-mailadres is al in gebruik.")
        XCTAssertEqual(AuthError.invalidEmail.localizedDescription, "Dit e-mailadres is ongeldig.")
        XCTAssertEqual(AuthError.weakPassword.localizedDescription, "Kies een sterker wachtwoord (minimaal 8 tekens en 1 cijfer).")
        XCTAssertEqual(AuthError.wrongCredentials.localizedDescription, "Onjuiste inloggegevens.")
        XCTAssertEqual(AuthError.network.localizedDescription, "Netwerkfout. Controleer je verbinding.")
        XCTAssertEqual(AuthError.tooManyRequests.localizedDescription, "Te veel pogingen. Probeer het later opnieuw.")
        XCTAssertEqual(AuthError.unauthenticated.localizedDescription, "Je bent niet ingelogd.")
        XCTAssertEqual(AuthError.unknown.localizedDescription, "Er is iets misgegaan. Probeer het later nog eens.")
    }
}
