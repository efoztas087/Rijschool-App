import SwiftUI

/// Admin-scherm: openstaande (pending) reserveringen met accepteer/weiger acties.
struct AdminAppointmentsView: View {
    @StateObject private var viewModel = AdminReservationsViewModel()

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemBackground).ignoresSafeArea()

                if viewModel.isLoading {
                    ProgressView("Laden…")
                }

                if !viewModel.isLoading && viewModel.pending.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "tray")
                            .font(.largeTitle)
                            .foregroundColor(.secondary)
                        Text("Geen openstaande afspraken")
                            .foregroundColor(.secondary)
                    }
                } else {
                    List {
                        ForEach(viewModel.pending) { res in
                            PendingReservationRow(
                                reservation: res,
                                accept: { Task { await viewModel.accept(res) } },
                                reject: { Task { await viewModel.reject(res) } }
                            )
                            .listRowSeparator(.hidden)
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Afspraken")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        Task {
                            viewModel.isLoading = true
                            viewModel.stopListening()
                            viewModel.startListening()
                        }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .accessibilityLabel("Verversen")
                }
            }
            .onAppear {
                viewModel.startListening()
            }
            .onDisappear {
                viewModel.stopListening()
            }
            .alert("Fout", isPresented: .constant(viewModel.errorMessage != nil)) {
                Button("OK") { viewModel.errorMessage = nil }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
    }
}

// MARK: - Rij
private struct PendingReservationRow: View {
    let reservation: Reservation
    let accept: () -> Void
    let reject: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 12) {
                // Initialen badge
                let initials = initialsFromName(reservation.userName ?? "Onbekend")
                Text(initials)
                    .font(.subheadline.bold())
                    .foregroundColor(.white)
                    .frame(width: 36, height: 36)
                    .background(Color.primaryGreen)
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text(reservation.userName ?? "Onbekende leerling")
                        .font(.headline)
                    Text(reservation.date.formatted(date: .abbreviated, time: .omitted))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()
            }

            HStack(spacing: 8) {
                Image(systemName: "clock")
                    .foregroundColor(.secondary)
                Text("\(reservation.timeSlot) – \(reservation.date.formatted(date: .omitted, time: .shortened))")
                    .font(.subheadline)
            }

            HStack(spacing: 12) {
                Button {
                    accept()
                } label: {
                    HStack {
                        Image(systemName: "checkmark")
                        Text("Accepteer")
                    }
                }
                .buttonStyle(GreenButtonStyle())

                Button {
                    reject()
                } label: {
                    HStack {
                        Image(systemName: "xmark")
                        Text("Weiger")
                    }
                }
                .buttonStyle(RedButtonStyle())
            }
            .padding(.top, 4)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.05), radius: 3, x: 0, y: 2)
        )
        .padding(.vertical, 6)
    }

    private func initialsFromName(_ name: String) -> String {
        let parts = name.split(separator: " ")
        let chars = parts.prefix(2).compactMap { $0.first }
        return String(chars).uppercased()
    }
}

// MARK: - Button styles
private struct GreenButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.bold())
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(Color.primaryGreen.opacity(configuration.isPressed ? 0.85 : 1.0))
            .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

private struct RedButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.bold())
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(Color.red.opacity(configuration.isPressed ? 0.85 : 1.0))
            .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

// MARK: - Thema kleur
private extension Color {
    static var primaryGreen: Color {
        Color(red: 0.12, green: 0.70, blue: 0.40)
    }
}

#Preview {
    AdminAppointmentsView()
}
