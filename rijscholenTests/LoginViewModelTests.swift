import XCTest
@testable import rijscholen

@MainActor
final class LoginViewModelTests: XCTestCase {
    func testLoginRoutesToVerifyWhenUnverified() async {
        let mock = AuthServiceMock()
        let app = AppState(auth: mock)
        let vm = LoginViewModel(appState: app, auth: mock)
        vm.email = "test@example.com"
        vm.password = "password1"
        vm.onChange()

        await vm.loginTapped()
        switch app.authStatus {
        case .emailUnverified:
            XCTAssertTrue(true)
        default:
            XCTFail("Expected emailUnverified")
        }
    }

    func testLoginRoutesToReadyWhenVerified() async {
        let mock = AuthServiceMock()
        mock.verified = true
        let app = AppState(auth: mock)
        let vm = LoginViewModel(appState: app, auth: mock)
        vm.email = "v@example.com"
        vm.password = "password1"
        vm.onChange()

        await vm.loginTapped()
        XCTAssertEqual(app.authStatus, .ready)
    }
}
