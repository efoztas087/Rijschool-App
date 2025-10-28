import Foundation
import FirebaseFirestore
import Combine

/// Centrale Firestore-dataservice voor reserveringen & beschikbaarheid.
final class FirebaseDatabaseService {

    // MARK: - Firestore
    private let db = Firestore.firestore()

    // MARK: - DayKey formatter (UTC/POSIX, vaste notatie)
    private let dayFormatter: DateFormatter = {
        let df = DateFormatter()
        df.calendar = Calendar(identifier: .iso8601)
        df.locale = Locale(identifier: "en_US_POSIX")
        df.timeZone = TimeZone(secondsFromGMT: 0)
        df.dateFormat = "yyyy-MM-dd"
        return df
    }()

    // MARK: - Helpers
    func makeDayKey(from date: Date) -> String { dayFormatter.string(from: date) }

    // MARK: - Reservations CRUD

    /// Maak een nieuwe reservering. Vereist dat `reservation.dayKey` al gezet is (yyyy-MM-dd).
    func createReservation(_ reservation: Reservation) async throws {
        _ = try await db.collection("reservations").addDocument(data: reservation.firestoreData)
    }

    /// Update status van een reservering (pending/accepted/rejected).
    func updateReservationStatus(id: String, to status: BookingStatus) async throws {
        try await db.collection("reservations").document(id).updateData([
            "status": status.rawValue
        ])
    }

    /// Haal alle pending reserveringen op (optioneel gefilterd op instructorID).
    func fetchPendingReservations(instructorID: String? = nil) async throws -> [Reservation] {
        var query: Query = db.collection("reservations").whereField("status", isEqualTo: BookingStatus.pending.rawValue)
        if let instructorID {
            query = query.whereField("instructorID", isEqualTo: instructorID)
        }
        let snap = try await query.order(by: "createdAt", descending: false).getDocuments()
        return snap.documents.compactMap { Reservation(document: $0) }
    }

    /// Realtime listener voor pending reserveringen (admin).
    func listenPendingReservations(instructorID: String? = nil,
                                   onChange: @escaping ([Reservation]) -> Void) -> ListenerRegistration {
        var query: Query = db.collection("reservations").whereField("status", isEqualTo: BookingStatus.pending.rawValue)
        if let instructorID {
            query = query.whereField("instructorID", isEqualTo: instructorID)
        }
        query = query.order(by: "createdAt", descending: false)

        return query.addSnapshotListener { snapshot, error in
            guard let docs = snapshot?.documents, error == nil else {
                onChange([])
                return
            }
            let items = docs.compactMap { Reservation(document: $0) }
            onChange(items)
        }
    }

    /// Haal accepted reserveringen op voor een specifieke dag (via dayKey).
    func fetchAcceptedReservations(for dayKey: String, instructorID: String? = nil) async throws -> [Reservation] {
        var query: Query = db.collection("reservations")
            .whereField("dayKey", isEqualTo: dayKey)
            .whereField("status", isEqualTo: BookingStatus.accepted.rawValue)

        if let instructorID {
            query = query.whereField("instructorID", isEqualTo: instructorID)
        }

        let snap = try await query.order(by: "date", descending: false).getDocuments()
        return snap.documents.compactMap { Reservation(document: $0) }
    }

    /// Realtime listener voor accepted reserveringen op een specifieke dag.
    func listenAcceptedReservations(for dayKey: String,
                                    instructorID: String? = nil,
                                    onChange: @escaping ([Reservation]) -> Void) -> ListenerRegistration {
        var query: Query = db.collection("reservations")
            .whereField("dayKey", isEqualTo: dayKey)
            .whereField("status", isEqualTo: BookingStatus.accepted.rawValue)

        if let instructorID {
            query = query.whereField("instructorID", isEqualTo: instructorID)
        }

        query = query.order(by: "date", descending: false)

        return query.addSnapshotListener { snapshot, error in
            guard let docs = snapshot?.documents, error == nil else {
                onChange([])
                return
            }
            let items = docs.compactMap { Reservation(document: $0) }
            onChange(items)
        }
    }

    /// Haal tellingen van accepted reserveringen per dag voor een maand.
    func fetchAcceptedCountsForMonth(month: Date,
                                     instructorID: String? = nil) async throws -> [String: Int] {
        let cal = Calendar(identifier: .iso8601)
        let startOfMonth = cal.date(from: cal.dateComponents([.year, .month], from: month))!
        let startOfNextMonth = cal.date(byAdding: .month, value: 1, to: startOfMonth)!

        let firstKey = makeDayKey(from: startOfMonth)
        let nextMonthFirstKey = makeDayKey(from: startOfNextMonth)

        var query: Query = db.collection("reservations")
            .whereField("dayKey", isGreaterThanOrEqualTo: firstKey)
            .whereField("dayKey", isLessThan: nextMonthFirstKey)
            .whereField("status", isEqualTo: BookingStatus.accepted.rawValue)

        if let instructorID {
            query = query.whereField("instructorID", isEqualTo: instructorID)
        }

        let snap = try await query.getDocuments()

        var counts: [String: Int] = [:]
        for doc in snap.documents {
            if let key = doc.data()["dayKey"] as? String {
                counts[key, default: 0] += 1
            }
        }
        return counts
    }

    // MARK: - Availability (blijft ongewijzigd; gebruikt geen FirestoreSwift)

    func setWeeklyAvailability(adminID: String, data: [String: Any]) async throws {
        try await db.collection("schedule")
            .document(adminID)
            .setData(["weeklyAvailability": data], merge: true)
    }

    func fetchWeeklyAvailability(adminID: String) async throws -> [String: Any] {
        let doc = try await db.collection("schedule").document(adminID).getDocument()
        return (doc.data()?["weeklyAvailability"] as? [String: Any]) ?? [:]
    }

    func setUnavailableDates(adminID: String, dates: [String]) async throws {
        try await db.collection("schedule")
            .document(adminID)
            .setData(["unavailableDates": dates], merge: true)
    }

    func fetchUnavailableDates(adminID: String) async throws -> [String] {
        let doc = try await db.collection("schedule").document(adminID).getDocument()
        return doc.data()?["unavailableDates"] as? [String] ?? []
    }

    func setUnavailableSlots(adminID: String, dayKey: String, slots: [String]) async throws {
        try await db.collection("schedule")
            .document(adminID)
            .setData(["unavailableSlots.\(dayKey)": slots], merge: true)
    }

    func fetchUnavailableSlots(adminID: String, dayKey: String) async throws -> [String] {
        let doc = try await db.collection("schedule").document(adminID).getDocument()
        let map = doc.data()?["unavailableSlots"] as? [String: [String]]
        return map?[dayKey] ?? []
    }
}
