//
//  Appointment.swift
//  rijscholen
//
//  Created by Efe Oztas on 16/10/2025.
//

import Foundation
import FirebaseFirestore

// Versie zonder FirebaseFirestoreSwift
struct Appointment: Identifiable, Codable {
    var id: String?
    var studentID: String
    var studentName: String
    var date: Date
    var time: String
    var status: String   // "pending", "accepted", "rejected"
    var createdAt: Date

    init(
        id: String? = nil,
        studentID: String,
        studentName: String,
        date: Date,
        time: String,
        status: String,
        createdAt: Date
    ) {
        self.id = id
        self.studentID = studentID
        self.studentName = studentName
        self.date = date
        self.time = time
        self.status = status
        self.createdAt = createdAt
    }
}

// Handmatige mapping helpers
extension Appointment {
    init?(document: QueryDocumentSnapshot) {
        let data = document.data()
        guard
            let studentID = data["studentID"] as? String,
            let studentName = data["studentName"] as? String,
            let time = data["time"] as? String,
            let status = data["status"] as? String,
            let dateTS = data["date"] as? Timestamp,
            let createdTS = data["createdAt"] as? Timestamp
        else {
            return nil
        }
        self.id = document.documentID
        self.studentID = studentID
        self.studentName = studentName
        self.date = dateTS.dateValue()
        self.time = time
        self.status = status
        self.createdAt = createdTS.dateValue()
    }

    var firestoreData: [String: Any] {
        [
            "studentID": studentID,
            "studentName": studentName,
            "date": Timestamp(date: date),
            "time": time,
            "status": status,
            "createdAt": Timestamp(date: createdAt)
        ]
    }
}
