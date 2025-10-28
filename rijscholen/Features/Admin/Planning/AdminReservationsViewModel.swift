import Foundation
import FirebaseFirestore
import Combine

@MainActor
final class AdminReservationsViewModel: ObservableObject {
    @Published var pending: [Reservation] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let service = FirebaseDatabaseService()
    private var listener: ListenerRegistration?
    private var logoutObserver: AnyCancellable?

    // In jouw app is er 1 admin; stel die hier in
    // VERVANG door jouw echte admin UID indien anders
    var instructorID: String? = "nhJHnvHCbjhrEtyrluuMwVesOTc2"

    init() {
        // Observeer centrale logout en ruim netjes op
        logoutObserver = NotificationCenter.default.publisher(for: .didLogout)
            .sink { [weak self] _ in
                self?.clear()
            }
    }

    deinit {
        listener?.remove()
        logoutObserver?.cancel()
    }

    // MARK: - Lifecycle
    func startListening() {
        stopListening()
        isLoading = true
        listener = service.listenPendingReservations(instructorID: instructorID) { [weak self] items in
            Task { @MainActor in
                self?.pending = items
                self?.isLoading = false
            }
        }
    }

    func stopListening() {
        listener?.remove()
        listener = nil
    }

    func clear() {
        stopListening()
        pending = []
        errorMessage = nil
        isLoading = false
    }

    // MARK: - Actions
    func accept(_ reservation: Reservation) async {
        await update(reservation, to: .accepted)
    }

    func reject(_ reservation: Reservation) async {
        await update(reservation, to: .rejected)
    }

    private func update(_ reservation: Reservation, to status: BookingStatus) async {
        guard let id = reservation.id else { return }
        do {
            try await service.updateReservationStatus(id: id, to: status)
        } catch {
            errorMessage = "Status bijwerken mislukt: \(error.localizedDescription)"
        }
    }
}
