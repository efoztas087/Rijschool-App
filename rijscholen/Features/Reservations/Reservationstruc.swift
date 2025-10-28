import Foundation
import FirebaseFirestore

/// Typeveilige status voor reserveringen.
/// De raw values blijven compatibel met bestaande Firestore-data.
enum BookingStatus: String, Codable, CaseIterable, Equatable {
    case pending
    case accepted
    case rejected
}

/// Hoofdmodel voor alle boekingen/reserveringen in de app.
/// Deze versie heeft géén afhankelijkheid van FirebaseFirestoreSwift.
struct Reservation: Identifiable, Codable {
    // Document ID (handmatig gezet vanuit snapshots)
    var id: String?

    // Wie boekt
    var userID: String
    var userName: String? // optioneel; kan later verrijkt worden

    // Aan wie de boeking gekoppeld is (admin/instructeur)
    var instructorID: String

    // Datum/tijd
    var date: Date                 // uit Firestore Timestamp
    var timeSlot: String           // "HH:mm"
    var dayKey: String             // "yyyy-MM-dd" (UTC/POSIX)

    // Status
    var status: BookingStatus

    // Metadata
    var createdAt: Date?

    init(
        id: String? = nil,
        userID: String,
        userName: String? = nil,
        instructorID: String,
        date: Date,
        timeSlot: String,
        dayKey: String,
        status: BookingStatus = .pending,
        createdAt: Date? = Date()
    ) {
        self.id = id
        self.userID = userID
        self.userName = userName
        self.instructorID = instructorID
        self.date = date
        self.timeSlot = timeSlot
        self.dayKey = dayKey
        self.status = status
        self.createdAt = createdAt
    }

    // MARK: - DayKey helper (UTC/POSIX)
    private static let posixDayFormatter: DateFormatter = {
        let df = DateFormatter()
        df.calendar = Calendar(identifier: .iso8601)
        df.locale = Locale(identifier: "en_US_POSIX")
        df.timeZone = TimeZone(secondsFromGMT: 0)
        df.dateFormat = "yyyy-MM-dd"
        return df
    }()

    static func makeDayKey(from date: Date) -> String {
        posixDayFormatter.string(from: date)
    }
}

// MARK: - Firestore helpers (zonder FirebaseFirestoreSwift)
extension Reservation {
    // Snapshot -> model (QueryDocumentSnapshot)
    init?(document: QueryDocumentSnapshot) {
        let data = document.data()

        // Vereiste velden
        guard
            let userID = data["userID"] as? String,
            let instructorID = data["instructorID"] as? String,
            let timeSlot = data["timeSlot"] as? String,
            let statusRaw = data["status"] as? String,
            let status = BookingStatus(rawValue: statusRaw)
        else {
            print("❌ Reservation decode: ontbrekende verplichte velden in \(document.documentID)")
            return nil
        }

        // Datums
        let dateTS = data["date"] as? Timestamp
        let createdTS = data["createdAt"] as? Timestamp

        // dayKey kan ontbreken; dan afleiden uit date
        let givenDayKey = data["dayKey"] as? String
        let date = dateTS?.dateValue() ?? Date()
        let dayKey = givenDayKey ?? Reservation.makeDayKey(from: date)

        self.id = document.documentID
        self.userID = userID
        self.userName = data["userName"] as? String
        self.instructorID = instructorID
        self.date = date
        self.timeSlot = timeSlot
        self.dayKey = dayKey
        self.status = status
        self.createdAt = createdTS?.dateValue()
    }

    // Snapshot -> model (DocumentSnapshot)
    init?(document: DocumentSnapshot) {
        guard let data = document.data() else {
            return nil
        }

        // Vereiste velden
        guard
            let userID = data["userID"] as? String,
            let instructorID = data["instructorID"] as? String,
            let timeSlot = data["timeSlot"] as? String,
            let statusRaw = data["status"] as? String,
            let status = BookingStatus(rawValue: statusRaw)
        else {
            print("❌ Reservation decode: ontbrekende verplichte velden in \(document.documentID)")
            return nil
        }

        // Datums
        let dateTS = data["date"] as? Timestamp
        let createdTS = data["createdAt"] as? Timestamp

        // dayKey kan ontbreken; dan afleiden uit date
        let givenDayKey = data["dayKey"] as? String
        let date = dateTS?.dateValue() ?? Date()
        let dayKey = givenDayKey ?? Reservation.makeDayKey(from: date)

        self.id = document.documentID
        self.userID = userID
        self.userName = data["userName"] as? String
        self.instructorID = instructorID
        self.date = date
        self.timeSlot = timeSlot
        self.dayKey = dayKey
        self.status = status
        self.createdAt = createdTS?.dateValue()
    }

    // Model -> dictionary (voor addDocument(data:) / updateData)
    var firestoreData: [String: Any] {
        var dict: [String: Any] = [
            "userID": userID,
            "instructorID": instructorID,
            "date": Timestamp(date: date),
            "timeSlot": timeSlot,
            "dayKey": dayKey,
            "status": status.rawValue
        ]
        if let userName {
            dict["userName"] = userName
        }
        if let createdAt {
            dict["createdAt"] = Timestamp(date: createdAt)
        } else {
            dict["createdAt"] = Timestamp(date: Date())
        }
        return dict
    }
}
