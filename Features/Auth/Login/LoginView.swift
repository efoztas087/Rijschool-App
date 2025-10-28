import SwiftUI

struct LoginView: View {
    @StateObject var viewModel: LoginViewModel
    @FocusState private var focus: Field?
    enum Field { case email, password }

    var body: some View {
        VStack(spacing: 16) {
            Text("Inloggen").font(.largeTitle).bold()

            TextField("E-mail", text: $viewModel.email)
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .textFieldStyle(.roundedBorder)
                .focused($focus, equals: .email)
                .submitLabel(.next)
                .onChange(of: viewModel.email) { _ in viewModel.onChange() }
                .onSubmit { focus = .password }
                .accessibilityLabel("E-mail")

            SecureField("Wachtwoord (min. 8, 1 cijfer)", text: $viewModel.password)
                .textContentType(.password)
                .textFieldStyle(.roundedBorder)
                .focused($focus, equals: .password)
                .submitLabel(.go)
                .onChange(of: viewModel.password) { _ in viewModel.onChange() }
                .onSubmit { Task { await viewModel.loginTapped() } }
                .accessibilityLabel("Wachtwoord")

            if case .error(let msg) = viewModel.state {
                ErrorBanner(text: msg)
            }

            Button {
                Task { await viewModel.loginTapped() }
            } label: {
                HStack {
                    if case .loading = viewModel.state { ProgressView().tint(.white) }
                    Text("Inloggen").fontWeight(.semibold)
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(!(viewModel.canSubmit) || (viewModel.state == .loading))

            NavigationLink("Nog geen account? Registreer") {
                RegisterView(viewModel: .init(appState: viewModel.appState))
            }
            .buttonStyle(SecondaryButtonStyle())
            .accessibilityLabel("Nog geen account? Registreer")

            Spacer()
        }
        .padding()
        .navigationTitle("Inloggen")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { focus = .email }
    }
}
