import XCTest
@testable import rijscholen

@MainActor
final class RegisterViewModelTests: XCTestCase {
    func testRegisterSetsUnverified() async {
        let mock = AuthServiceMock()
        let app = AppState(auth: mock)
        let vm = RegisterViewModel(appState: app, auth: mock)
        vm.firstName = "A"
        vm.email = "a@b.com"
        vm.password = "password1"
        vm.onChange()

        await vm.registerTapped()
        switch app.authStatus {
        case .emailUnverified:
            XCTAssertTrue(true)
        default:
            XCTFail("Expected emailUnverified")
        }
    }
}
