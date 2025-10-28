import SwiftUI
import Combine
import FirebaseAuth
import FirebaseFirestore

// MARK: - ReservationsView
struct ReservationsView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var showReservationSheet = false
    @AppStorage("isLoggedIn") var isLoggedIn = false
    @StateObject private var viewModel: ReservationsViewModel

    // Externe injectie van de ViewModel (zoals gebruikt in RijschoolApp en Preview)
    init(viewModel: ReservationsViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        NavigationView {
            ZStack {
                backgroundView
                content
                loadingOverlays
            }
            .alert("Reservering is gestuurd en wacht op bevestiging van de instructeur.",
                   isPresented: $viewModel.showPopup) {
                Button("OK", role: .cancel) {}
            }
            .task { await viewModel.fetchMyReservations() }
            .navigationTitle("Reserveringen")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Sections

    private var backgroundView: some View {
        LinearGradient(
            gradient: Gradient(colors: [Color(red: 0.93, green: 0.96, blue: 1.0), .white]),
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 16) {
            headerSection
            myReservationsSection
            newReservationButton
            logoutButton
            Spacer(minLength: 8)
        }
    }

    private var headerSection: some View {
        Text("Mijn afspraken")
            .font(.title2.bold())
            .padding(.horizontal)
    }

    private var myReservationsSection: some View {
        Group {
            if viewModel.myReservations.isEmpty {
                Text("Nog geen reserveringen.")
                    .foregroundColor(.secondary)
                    .padding(.horizontal)
            } else {
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(viewModel.myReservations) { reservation in
                            ReservationCard(reservation: reservation)
                                .padding(.horizontal)
                        }
                    }
                }
            }
        }
    }

    private var newReservationButton: some View {
        Button(action: { showReservationSheet = true }) {
            Text("Nieuwe reservering maken")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(14)
                .padding(.horizontal)
        }
        .sheet(isPresented: $showReservationSheet) {
            ReservationSheetView(viewModel: viewModel)
        }
    }

    private var logoutButton: some View {
        Button {
            Task { try? await appState.logout() }
        } label: {
            Text("Uitloggen")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.red)
                .foregroundColor(.white)
                .cornerRadius(14)
                .padding(.horizontal)
        }
        .accessibilityLabel("Uitloggen")
    }

    private var loadingOverlays: some View {
        Group {
            if viewModel.isBooking {
                ProgressView("Opslaan…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.black.opacity(0.1))
            }
            if viewModel.isLoading {
                ProgressView("Laden...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.white.opacity(0.5))
            }
        }
    }
}

// MARK: - Subviews

private struct ReservationCard: View {
    let reservation: Reservation

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(reservation.date.formatted(date: .abbreviated, time: .omitted))
                    .font(.headline)
                Text(reservation.timeSlot)
                    .font(.subheadline)
            }
            Spacer()
            StatusBadge(status: reservation.status)
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
        .shadow(color: .black.opacity(0.05), radius: 3, x: 0, y: 2)
    }
}

private struct StatusBadge: View {
    let status: BookingStatus

    var body: some View {
        Text(status.rawValue.capitalized)
            .font(.footnote.bold())
            .foregroundColor(color)
            .padding(8)
            .background(Color.white.opacity(0.6))
            .cornerRadius(8)
            .accessibilityLabel(Text("Status: \(status.rawValue)"))
    }

    private var color: Color {
        switch status {
        case .pending:  return .orange
        case .accepted: return .green
        case .rejected: return .red
        }
    }
}

// MARK: - Tijdslotbutton (zoals in jouw design)
struct TimeSlotButton: View {
    let slot: String
    let selected: Bool
    let tap: () -> Void

    var body: some View {
        Button(action: tap) {
            HStack {
                Circle()
                    .fill(selected ? .white : Color.blue.opacity(0.4))
                    .frame(width: 10, height: 10)
                Text(slot)
                    .font(.headline)
                    .foregroundColor(selected ? .white : .primary)
                Spacer()
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(selected ? Color.blue : Color.white.opacity(0.7))
                    .shadow(color: .black.opacity(0.05), radius: 3, x: 0, y: 2)
            )
        }
    }
}

// MARK: - Sheet
struct ReservationSheetView: View {
    @ObservedObject var viewModel: ReservationsViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var currentMonth = Date()

    private var monthYearTitle: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: currentMonth)
    }

    private var daysInMonth: [Date] {
        var dates: [Date] = []
        let calendar = Calendar.current
        let range = calendar.range(of: .day, in: .month, for: currentMonth)!
        let components = calendar.dateComponents([.year, .month], from: currentMonth)
        for day in range {
            if let date = calendar.date(from: DateComponents(year: components.year, month: components.month, day: day)) {
                dates.append(date)
            }
        }
        return dates
    }

    private func changeMonth(by value: Int) {
        if let newMonth = Calendar.current.date(byAdding: .month, value: value, to: currentMonth) {
            currentMonth = newMonth
        }
    }

    var body: some View {
        NavigationView {
            ZStack {
                VStack {
                    Text("Nieuwe reservering")
                        .font(.title2.bold())
                        .padding()

                    calendarSection
                    timeSlotsSection
                    Spacer()
                    confirmButton
                }

                if viewModel.isBooking {
                    Color.black.opacity(0.3)
                        .ignoresSafeArea()
                        .overlay(
                            ProgressView("Bezig met reserveren…")
                                .padding()
                                .background(Color.white)
                                .cornerRadius(14)
                        )
                }
            }
        }
    }

    // MARK: - Sections (Sheet)

    private var calendarSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(monthYearTitle)
                .font(.headline)
                .padding(.horizontal)

            HStack {
                Button(action: { changeMonth(by: -1) }) {
                    Image(systemName: "chevron.left")
                }
                Spacer()
                Button(action: { changeMonth(by: 1) }) {
                    Image(systemName: "chevron.right")
                }
            }
            .font(.subheadline.bold())
            .padding(.horizontal, 24)

            HStack {
                ForEach(["Ma", "Di", "Wo", "Do", "Vr", "Za", "Zo"], id: \.self) { day in
                    Text(day)
                        .frame(maxWidth: .infinity)
                        .font(.caption.bold())
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal, 8)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 12) {
                ForEach(daysInMonth, id: \.self) { date in
                    let isPast = date < Calendar.current.startOfDay(for: Date())
                    Button(action: {
                        guard !isPast else { return }
                        viewModel.selectedDate = date
                        Task { await viewModel.loadAvailableSlots(for: date) }
                    }) {
                        Text("\(Calendar.current.component(.day, from: date))")
                            .frame(width: 38, height: 38)
                            .background(
                                Calendar.current.isDate(date, inSameDayAs: viewModel.selectedDate)
                                ? Color.blue
                                : Color.blue.opacity(0.1)
                            )
                            .foregroundColor(
                                isPast ? .gray : (
                                    Calendar.current.isDate(date, inSameDayAs: viewModel.selectedDate)
                                    ? .white : .blue
                                )
                            )
                            .clipShape(Circle())
                    }
                    .disabled(isPast)
                }
            }
            .padding(.horizontal, 12)
        }
        .padding(.top, 10)
    }

    private var timeSlotsSection: some View {
        Group {
            if !viewModel.availableSlots.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Selecteer Tijd")
                        .font(.headline)
                        .padding(.horizontal)

                    Text("Beschikbare tijden voor \(viewModel.selectedDate.formatted(date: .abbreviated, time: .omitted))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)

                    ScrollView {
                        VStack(spacing: 10) {
                            ForEach(viewModel.availableSlots, id: \.self) { slot in
                                TimeSlotButton(
                                    slot: slot,
                                    selected: viewModel.selectedTimeSlot == slot
                                ) {
                                    viewModel.selectedTimeSlot = slot
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.top, 8)
            } else if !viewModel.isLoading {
                Text("Kies een datum om beschikbare tijden te zien.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .padding(.horizontal)
                    .padding(.top, 8)
            }
        }
    }

    private var confirmButton: some View {
        Group {
            if let slot = viewModel.selectedTimeSlot {
                Button {
                    Task {
                        viewModel.isBooking = true
                        await viewModel.bookSelectedSlot()
                        try? await Task.sleep(nanoseconds: 400_000_000)
                        viewModel.isBooking = false
                        dismiss()
                    }
                } label: {
                    Text("Bevestig reservering voor \(slot)")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(14)
                        .padding(.horizontal)
                }
                .disabled(viewModel.isBooking)
            } else {
                Text("Selecteer eerst een tijdslot.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .padding(.bottom)
            }
        }
    }
}

#Preview {
    ReservationsView(viewModel: ReservationsViewModel())
}
