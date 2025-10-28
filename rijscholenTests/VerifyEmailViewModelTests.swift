import XCTest
@testable import rijscholen

@MainActor
final class VerifyEmailViewModelTests: XCTestCase {
    func testResendThrottling() async {
        let mock = AuthServiceMock()
        let app = AppState(auth: mock)
        let vm = VerifyEmailViewModel(appState: app, auth: mock)

        await vm.resend()
        await vm.resend()
        if case .info(let msg) = vm.state {
            XCTAssertTrue(msg.contains("opnieuw"))
        } else {
            XCTFail("Expected info state")
        }
    }

    func testReloadToReady() async {
        let mock = AuthServiceMock()
        mock.verified = true
        let app = AppState(auth: mock)
        let vm = VerifyEmailViewModel(appState: app, auth: mock)

        await vm.reloadAndCheck()
        XCTAssertEqual(app.authStatus, .ready)
    }
}
