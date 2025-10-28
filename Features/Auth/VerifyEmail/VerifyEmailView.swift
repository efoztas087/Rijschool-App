import SwiftUI

struct VerifyEmailView: View {
    @StateObject var viewModel: VerifyEmailViewModel
    let emailOverride: String?

    init(viewModel: VerifyEmailViewModel, emailOverride: String? = nil) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.emailOverride = emailOverride
    }

    var body: some View {
        VStack(spacing: 16) {
            Text("Bevestig je e-mail").font(.largeTitle).bold()
            Text("We hebben een verificatiemail gestuurd naar \(emailOverride ?? viewModel.emailText).")
                .multilineTextAlignment(.center)

            if case .error(let msg) = viewModel.state {
                ErrorBanner(text: msg)
            } else if case .info(let msg) = viewModel.state {
                ErrorBanner(text: msg)
            }

            Button {
                Task { await viewModel.reloadAndCheck() }
            } label: {
                HStack {
                    if case .checking = viewModel.state { ProgressView().tint(.white) }
                    Text("Ik heb mijn e-mail bevestigd").fontWeight(.semibold)
                }
            }
            .buttonStyle(PrimaryButtonStyle())

            Button {
                Task { await viewModel.resend() }
            } label: {
                HStack {
                    if case .sending = viewModel.state { ProgressView().tint(.white) }
                    if viewModel.resendDisabled {
                        Text("Stuur e-mail opnieuw (\(viewModel.resendCountdown)s)")
                            .fontWeight(.semibold)
                    } else {
                        Text("Stuur e-mail opnieuw").fontWeight(.semibold)
                    }
                }
            }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(viewModel.resendDisabled)

            Spacer()

            Button("Uitloggen") { viewModel.logout() }
                .foregroundColor(.red)
                .accessibilityLabel("Uitloggen")
        }
        .padding()
        .navigationBarBackButtonHidden(true)
    }
}
