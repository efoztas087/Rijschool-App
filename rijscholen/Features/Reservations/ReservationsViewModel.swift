import SwiftUI
import Combine
import FirebaseAuth
import FirebaseFirestore

@MainActor
class ReservationsViewModel: ObservableObject {
    func signOut(appState: AppState) {
        do {
            try Auth.auth().signOut()
            appState.authStatus = .loggedOut
        } catch {
            print("❌ Fout bij uitloggen: \(error.localizedDescription)")
        }
    }

    @Published var selectedDate: Date = Date()
    @Published var selectedTimeSlot: String? = nil
    @Published var availableSlots: [String] = []
    @Published var showPopup: Bool = false
    @Published var isLoading: Bool = false
    @Published var isBooking: Bool = false
    @Published var myReservations: [Reservation] = []

    private let db = Firestore.firestore()
    private let allSlots = [
        "08:00", "09:00", "10:00", "11:00",
        "12:00", "13:00", "14:00", "15:00"
    ]

    private let adminUID = "nhJHnvHCbjhrEtyrluuMwVesOTc2"

    private lazy var dayKeyFormatter: DateFormatter = {
        let df = DateFormatter()
        df.calendar = Calendar(identifier: .iso8601)
        df.locale = Locale(identifier: "en_US_POSIX")
        df.timeZone = TimeZone(secondsFromGMT: 0)
        df.dateFormat = "yyyy-MM-dd"
        return df
    }()

    private func makeDayKey(from date: Date) -> String {
        dayKeyFormatter.string(from: date)
    }

    // MARK: - Laad beschikbare tijdsloten
    func loadAvailableSlots(for date: Date) async {
        isLoading = true
        defer { isLoading = false }

        guard let userID = Auth.auth().currentUser?.uid else { return }

        let cal = Calendar.current
        let startOfDay = cal.startOfDay(for: date)
        let endOfDay = cal.date(byAdding: .day, value: 1, to: startOfDay)!

        do {
            let snap = try await db.collection("reservations")
                .whereField("date", isGreaterThanOrEqualTo: Timestamp(date: startOfDay))
                .whereField("date", isLessThan: Timestamp(date: endOfDay))
                .getDocuments()

            let bookedSlots = snap.documents.compactMap { $0["timeSlot"] as? String }
            let userHasReservation = snap.documents.contains { $0["userID"] as? String == userID }

            self.availableSlots = userHasReservation ? [] : allSlots.filter { !bookedSlots.contains($0) }
        } catch {
            print("❌ Fout bij laden van slots: \(error.localizedDescription)")
            self.availableSlots = allSlots
        }
    }

    // MARK: - Maak een reservering
    func bookSelectedSlot() async {
        guard let user = Auth.auth().currentUser,
              let time = selectedTimeSlot else { return }

        isBooking = true
        defer { isBooking = false }

        do {
            // 1) Naam ophalen
            let userDoc = try await db.collection("users").document(user.uid).getDocument()
            let firstName = userDoc.get("firstName") as? String ?? ""
            let lastName = userDoc.get("lastName") as? String ?? ""
            let userName = "\(firstName) \(lastName)".trimmingCharacters(in: .whitespacesAndNewlines)

            // 2) dayKey maken
            let dayKey = makeDayKey(from: selectedDate)

            // 3) Instructor ID: vaste admin UID
            let instructorID = adminUID

            // 4) Data dictionary bouwen en schrijven
            let data: [String: Any] = [
                "userID": user.uid,
                "userName": userName,
                "instructorID": instructorID,
                "date": Timestamp(date: selectedDate),
                "timeSlot": time,
                "dayKey": dayKey,
                "status": BookingStatus.pending.rawValue,
                "createdAt": Timestamp(date: Date())
            ]

            _ = try await db.collection("reservations").addDocument(data: data)

            print("✅ Nieuwe reservering toegevoegd voor \(userName) om \(time) op \(selectedDate)")

            try? await Task.sleep(nanoseconds: 500_000_000)
            await fetchMyReservations()

            self.showPopup = true
            self.selectedTimeSlot = nil

        } catch {
            print("❌ Fout bij reserveren: \(error.localizedDescription)")
        }
    }

    // MARK: - Haal bestaande reserveringen op
    func fetchMyReservations() async {
        guard let user = Auth.auth().currentUser else {
            print("❌ Geen ingelogde gebruiker gevonden.")
            return
        }
        print("👤 Ophalen reserveringen voor userID: \(user.uid)")

        do {
            let snapshot = try await db.collection("reservations")
                .whereField("userID", isEqualTo: user.uid)
                .order(by: "createdAt", descending: true)
                .getDocuments()

            print("📦 Aantal documenten gevonden: \(snapshot.documents.count)")

            let reservations = snapshot.documents.compactMap { Reservation(document: $0) }

            self.myReservations = reservations

        } catch {
            print("🔥 Firestore fout bij ophalen: \(error.localizedDescription)")
        }
    }
}

