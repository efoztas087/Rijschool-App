//
//  PlanningViewModel.swift
//  rijscholen
//
//  Created by Efe Oztas on 16/10/2025.
//

import Foundation
import FirebaseFirestore
import Combine

@MainActor
final class PlanningViewModel: ObservableObject {

    // Ingelogde admin/instructeur ID (in jouw geval: één vaste admin)
    var instructorID: String? = "nhJHnvHCbjhrEtyrluuMwVesOTc2"

    // Externe service
    private let service = FirebaseDatabaseService()

    // UI State
    @Published var selectedDate: Date = Date()
    @Published var dayReservations: [Reservation] = []     // accepted reserveringen op geselecteerde dag
    @Published var monthCounts: [String: Int] = [:]        // dayKey -> aantal accepted (voor bullet calendar)
    @Published var isLoadingDay: Bool = false
    @Published var isLoadingMonth: Bool = false

    // Realtime listener voor de geselecteerde dag
    private var dayListener: ListenerRegistration?

    // Logout observer
    private var logoutObserver: AnyCancellable?

    init() {
        // Observeer centrale logout en ruim netjes op
        logoutObserver = NotificationCenter.default.publisher(for: .didLogout)
            .sink { [weak self] _ in
                self?.stopDayListener()
                self?.clear()
            }
    }

    deinit {
        dayListener?.remove()
        logoutObserver?.cancel()
    }

    // MARK: - Public API

    /// Laad tellingen (accepted) voor de zichtbare maand. Gebruik dit wanneer je naar een andere maand navigeert.
    func loadMonthCounts(for month: Date) async {
        isLoadingMonth = true
        defer { isLoadingMonth = false }
        do {
            let counts = try await service.fetchAcceptedCountsForMonth(month: month, instructorID: instructorID)
            self.monthCounts = counts
        } catch {
            print("❌ Fout bij laden maand-tellingen: \(error.localizedDescription)")
            self.monthCounts = [:]
        }
    }

    /// Laad accepted reserveringen voor de geselecteerde dag (eenmalig, zonder listener).
    func loadSelectedDay() async {
        isLoadingDay = true
        defer { isLoadingDay = false }
        let key = service.makeDayKey(from: selectedDate)
        do {
            let items = try await service.fetchAcceptedReservations(for: key, instructorID: instructorID)
            self.dayReservations = items
        } catch {
            print("❌ Fout bij laden dag-reserveringen: \(error.localizedDescription)")
            self.dayReservations = []
        }
    }

    /// Start een realtime listener voor de geselecteerde dag (accepted).
    func startDayListener() {
        stopDayListener()
        let key = service.makeDayKey(from: selectedDate)
        self.dayListener = service.listenAcceptedReservations(for: key, instructorID: instructorID) { [weak self] items in
            Task { @MainActor in
                self?.dayReservations = items
            }
        }
    }

    /// Stop de realtime listener voor de dag.
    func stopDayListener() {
        dayListener?.remove()
        dayListener = nil
    }

    /// Call wanneer de gebruiker een dag selecteert in de kalender.
    func select(date: Date) {
        selectedDate = date
        // Optie A: eenmalig laden
        Task { await loadSelectedDay() }
        // Optie B: realtime updates
        startDayListener()
    }

    /// Helper: aantal bullets (0..3) voor een dag, op basis van monthCounts.
    func bulletCount(for date: Date) -> Int {
        let key = service.makeDayKey(from: date)
        let count = monthCounts[key] ?? 0
        // Toon max 3 bullets voor de UI
        return min(count, 3)
    }

    /// Convenience voor de kalender: is er iets op deze dag?
    func hasAccepted(on date: Date) -> Bool {
        let key = service.makeDayKey(from: date)
        return (monthCounts[key] ?? 0) > 0
    }

    /// Opruimen (bijv. bij uitloggen of view verdwijnen).
    func clear() {
        stopDayListener()
        dayReservations = []
        monthCounts = [:]
        isLoadingDay = false
        isLoadingMonth = false
    }
}
