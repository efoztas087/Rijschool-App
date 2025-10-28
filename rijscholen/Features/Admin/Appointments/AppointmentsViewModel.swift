//
//  AppointmentsViewModel.swift
//  rijscholen
//
//  Created by Efe Oztas on 16/10/2025.
//

import Foundation
import FirebaseFirestore
import Combine

@MainActor
final class AppointmentsViewModel: ObservableObject {

    // Admin-panel toont reserveringen uit dezelfde collectie als de leerling:
    @Published var reservations: [Reservation] = []

    // UI-state
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    // Optioneel: filter op specifieke instructeur/admin
    // Laat deze nil als je alle pending reserveringen wilt zien.
    private let instructorIDFilter: String?

    private let db = Firestore.firestore()

    init(instructorIDFilter: String? = nil) {
        self.instructorIDFilter = instructorIDFilter
    }

    // Ophalen van alle "pending" reserveringen uit 'reservations'
    // Gesorteerd op 'createdAt' (vereist samengestelde index).
    func fetchPendingReservations() async {
        isLoading = true
        errorMessage = nil

        var query: Query = db.collection("reservations")
            .whereField("status", isEqualTo: "pending")

        if let instructorID = instructorIDFilter {
            query = query.whereField("instructorID", isEqualTo: instructorID)
            print("🔎 Admin fetch met filter: status = pending, instructorID = \(instructorID)")
        } else {
            print("🔎 Admin fetch zonder instructor-filter: status = pending")
        }

        // Sorteren op createdAt
        query = query.order(by: "createdAt", descending: false)
        print("🔎 Query collectie: reservations, orderBy: createdAt ASC")

        do {
            let snapshot = try await query.getDocuments()
            let items = snapshot.documents.compactMap { Reservation(document: $0) }
            self.reservations = items
            print("✅ Admin: fetched pending reservations: \(items.count)")
        } catch {
            let msg = error.localizedDescription
            self.errorMessage = msg
            print("❌ Admin: fout bij ophalen reserveringen: \(msg)")
        }

        isLoading = false
    }

    // Status bijwerken naar accepted of rejected in 'reservations'
    func updateStatus(for reservation: Reservation, to newStatus: BookingStatus) async {
        guard let id = reservation.id else {
            self.errorMessage = "Reservering heeft geen geldig ID."
            return
        }
        errorMessage = nil
        do {
            try await db.collection("reservations").document(id).updateData([
                "status": newStatus.rawValue
            ])
            print("✅ Admin: status geüpdatet naar \(newStatus.rawValue) voor id \(id)")
            // Simpele refresh (je kunt dit vervangen door een realtime listener)
            await fetchPendingReservations()
        } catch {
            let msg = error.localizedDescription
            self.errorMessage = msg
            print("❌ Admin: fout bij updaten status: \(msg)")
        }
    }
}
