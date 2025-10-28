import SwiftUI
import FirebaseAuth
import Combine

struct AdminAvailabilityView: View {
    @StateObject private var vm = AdminAvailabilityViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header

                    VStack(spacing: 12) {
                        ForEach(0..<7, id: \.self) { index in
                            DayAvailabilityRow(
                                day: vm.days[index],
                                toggle: { vm.toggleDay(index) },
                                changeStart: { new in vm.changeStart(index, new) },
                                changeEnd: { new in vm.changeEnd(index, new) }
                            )
                        }
                    }
                    .padding(.horizontal)

                    HStack {
                        Text("Totaal per week")
                            .font(.subheadline)
                        Spacer()
                        Text("\(vm.totalHours, specifier: "%.0f") uur")
                            .font(.subheadline.bold())
                            .foregroundColor(.primaryGreen)
                    }
                    .padding(.horizontal)

                    Button {
                        Task { await vm.save() }
                    } label: {
                        HStack {
                            Image(systemName: "tray.and.arrow.down")
                            Text("Opslaan").fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.black)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)

                    // Placeholder voor vakanties/uitzonderingen
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Vakantie & Vrije Dagen")
                            .font(.headline)
                        Text("Binnenkort beschikbaar")
                            .foregroundColor(.secondary)
                            .font(.subheadline)
                            .frame(maxWidth: .infinity, minHeight: 80)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(Color(.systemBackground))
                                    .shadow(color: .black.opacity(0.05), radius: 3, x: 0, y: 2)
                            )
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)
                }
            }
            .navigationTitle("Beschikbaarheid")
            .task { await vm.load() }
            .alert("Fout", isPresented: $vm.showError) {
                Button("OK") { vm.errorMessage = nil }
            } message: {
                Text(vm.errorMessage ?? "")
            }
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Weekbeschikbaarheid").font(.title3.bold())
                Text("Stel je werkdagen in").foregroundColor(.secondary).font(.subheadline)
            }
            Spacer()
            Text("\(vm.enabledDaysCount) dagen")
                .font(.caption.bold())
                .foregroundColor(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.primaryGreen)
                .clipShape(Capsule())
        }
        .padding(.horizontal)
        .padding(.top, 8)
    }
}

// MARK: - ViewModel
@MainActor
final class AdminAvailabilityViewModel: ObservableObject {
    struct Day: Identifiable {
        let id = UUID()
        let index: Int // 1..7 (Ma..Zo)
        var name: String
        var enabled: Bool
        var start: String // "HH:mm"
        var end: String   // "HH:mm"
    }

    @Published var days: [Day] = []
    @Published var errorMessage: String?
    @Published var showError: Bool = false

    private let service = FirebaseDatabaseService()
    private var logoutObserver: AnyCancellable?

    private var adminID: String? {
        Auth.auth().currentUser?.uid
    }

    init() {
        // Default: Ma–Vr 09:00–17:00, Za 10:00–15:00, Zo uit
        days = [
            Day(index: 1, name: "Maandag", enabled: true,  start: "09:00", end: "17:00"),
            Day(index: 2, name: "Dinsdag", enabled: true,  start: "09:00", end: "17:00"),
            Day(index: 3, name: "Woensdag", enabled: true, start: "09:00", end: "17:00"),
            Day(index: 4, name: "Donderdag", enabled: true,start: "09:00", end: "17:00"),
            Day(index: 5, name: "Vrijdag", enabled: true,  start: "09:00", end: "17:00"),
            Day(index: 6, name: "Zaterdag", enabled: false,start: "10:00", end: "15:00"),
            Day(index: 7, name: "Zondag", enabled: false, start: "10:00", end: "15:00")
        ]

        // Observeer logout om state op te ruimen
        logoutObserver = NotificationCenter.default.publisher(for: .didLogout)
            .sink { [weak self] _ in
                self?.clear()
            }
    }

    deinit {
        logoutObserver?.cancel()
    }

    var enabledDaysCount: Int { days.filter { $0.enabled }.count }

    var totalHours: Double {
        days.reduce(0) { sum, d in
            guard d.enabled, let s = timeToMinutes(d.start), let e = timeToMinutes(d.end), e > s else { return sum }
            return sum + Double(e - s) / 60.0
        }
    }

    func toggleDay(_ idx: Int) { days[idx].enabled.toggle() }
    func changeStart(_ idx: Int, _ new: String) { days[idx].start = new }
    func changeEnd(_ idx: Int, _ new: String) { days[idx].end = new }

    func load() async {
        guard let adminID else { return }
        do {
            let wa = try await service.fetchWeeklyAvailability(adminID: adminID)
            // Parse naar days
            var updated = days
            for i in 1...7 {
                if let dict = wa["\(i)"] as? [String: Any] {
                    let enabled = dict["enabled"] as? Bool ?? updated[i-1].enabled
                    let start = dict["start"] as? String ?? updated[i-1].start
                    let end = dict["end"] as? String ?? updated[i-1].end
                    updated[i-1].enabled = enabled
                    updated[i-1].start = start
                    updated[i-1].end = end
                }
            }
            self.days = updated
        } catch {
            self.errorMessage = "Kon beschikbaarheid niet laden: \(error.localizedDescription)"
            self.showError = true
        }
    }

    func save() async {
        guard let adminID else { return }
        var data: [String: Any] = [:]
        for d in days {
            data["\(d.index)"] = [
                "enabled": d.enabled,
                "start": d.start,
                "end": d.end
            ]
        }
        do {
            try await service.setWeeklyAvailability(adminID: adminID, data: data)
        } catch {
            self.errorMessage = "Opslaan mislukt: \(error.localizedDescription)"
            self.showError = true
        }
    }

    func clear() {
        // Voor nu alleen state resetten
        self.errorMessage = nil
        self.showError = false
        // Als je hier nog listeners toevoegt in de toekomst, cancel ze ook hier.
    }

    private func timeToMinutes(_ t: String) -> Int? {
        let parts = t.split(separator: ":")
        guard parts.count == 2,
              let h = Int(parts[0]),
              let m = Int(parts[1]) else { return nil }
        return h * 60 + m
    }
}

// MARK: - Dag-rij
private struct DayAvailabilityRow: View {
    var day: AdminAvailabilityViewModel.Day
    let toggle: () -> Void
    let changeStart: (String) -> Void
    let changeEnd: (String) -> Void

    private let times: [String] = stride(from: 8, through: 20, by: 1).flatMap { h in
        ["\(String(format: "%02d", h)):00", "\(String(format: "%02d", h)):30"]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Toggle(isOn: Binding(
                    get: { day.enabled },
                    set: { _ in toggle() }
                )) {
                    Text(day.name).font(.headline)
                }
                .toggleStyle(SwitchToggleStyle(tint: .primaryGreen))

                Spacer()

                Text(hourBadge)
                    .font(.caption.bold())
                    .foregroundColor(.primaryGreen)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.primaryGreen.opacity(0.1))
                    .clipShape(Capsule())
            }

            if day.enabled {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Start").font(.caption).foregroundColor(.secondary)
                        Menu {
                            ForEach(times, id: \.self) { t in
                                Button(t) { changeStart(t) }
                            }
                        } label: {
                            label(t: day.start)
                        }
                    }

                    Spacer()

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Eind").font(.caption).foregroundColor(.secondary)
                        Menu {
                            ForEach(times, id: \.self) { t in
                                Button(t) { changeEnd(t) }
                            }
                        } label: {
                            label(t: day.end)
                        }
                    }
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.05), radius: 3, x: 0, y: 2)
        )
    }

    private var hourBadge: String {
        guard day.enabled,
              let s = timeToMinutes(day.start),
              let e = timeToMinutes(day.end),
              e > s else { return "0u" }
        return "\(Int(Double(e - s) / 60.0))u"
    }

    private func label(t: String) -> some View {
        HStack {
            Text(t).font(.subheadline.bold())
            Image(systemName: "chevron.down").font(.caption)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(Color.primaryGreen.opacity(0.1))
        .foregroundColor(.primary)
        .cornerRadius(8)
    }

    private func timeToMinutes(_ t: String) -> Int? {
        let parts = t.split(separator: ":")
        guard parts.count == 2,
              let h = Int(parts[0]),
              let m = Int(parts[1]) else { return nil }
        return h * 60 + m
    }
}

// MARK: - Thema kleur
private extension Color {
    static var primaryGreen: Color {
        Color(red: 0.12, green: 0.70, blue: 0.40)
    }
}

#Preview {
    AdminAvailabilityView()
}
