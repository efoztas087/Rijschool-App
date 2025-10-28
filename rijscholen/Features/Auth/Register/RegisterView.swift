import SwiftUI

struct RegisterView: View {
    @StateObject var viewModel: RegisterViewModel
    @FocusState private var focus: Field?
    enum Field { case first, last, address, email, password }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text("Account aanmaken").font(.largeTitle).bold()

                TextField("Voornaam", text: $viewModel.firstName)
                    .textFieldStyle(.roundedBorder)
                    .focused($focus, equals: .first)
                    .submitLabel(.next)
                    .onChange(of: viewModel.firstName) { _ in viewModel.onChange() }
                    .accessibilityLabel("Voornaam")

                TextField("Achternaam (optioneel)", text: $viewModel.lastName)
                    .textFieldStyle(.roundedBorder)
                    .focused($focus, equals: .last)
                    .submitLabel(.next)
                    .onChange(of: viewModel.lastName) { _ in viewModel.onChange() }
                    .accessibilityLabel("Achternaam")
                
                TextField("Adres", text: $viewModel.address)
                    .textFieldStyle(.roundedBorder)
                    .focused($focus, equals: .address)
                    .submitLabel(.next)
                    .onChange(of: viewModel.address) { _ in viewModel.onChange() }
                    .accessibilityLabel("Adres")

                TextField("E-mail", text: $viewModel.email)
                    .keyboardType(.emailAddress)
                    .textFieldStyle(.roundedBorder)
                    .focused($focus, equals: .email)
                    .submitLabel(.next)
                    .onChange(of: viewModel.email) { _ in viewModel.onChange() }
                    .accessibilityLabel("E-mail")

                SecureField("Wachtwoord (min. 8, 1 cijfer)", text: $viewModel.password)
                    .textFieldStyle(.roundedBorder)
                    .focused($focus, equals: .password)
                    .submitLabel(.done)
                    .onChange(of: viewModel.password) { _ in viewModel.onChange() }
                    .accessibilityLabel("Wachtwoord")

                if case .error(let msg) = viewModel.state {
                    ErrorBanner(text: msg)
                }

                Button {
                    Task { await viewModel.registerTapped() }
                } label: {
                    HStack {
                        if case .loading = viewModel.state { ProgressView().tint(.white) }
                        Text("Account aanmaken").fontWeight(.semibold)
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!viewModel.canSubmit || (viewModel.state == .loading))

                Spacer(minLength: 20)
            }
            .padding()
        }
        .navigationTitle("Registreren")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { focus = .first }
    }
}
