//
//  PlanningView.swift
//  rijscholen
//
//  Created by Efe Oztas on 16/10/2025.
//

import SwiftUI

struct PlanningView: View {
    @StateObject private var viewModel = PlanningViewModel()

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemBackground).ignoresSafeArea()

                VStack(alignment: .leading, spacing: 16) {
                    Text("Selecteer Datum")
                        .font(.headline)
                        .padding(.horizontal)

                    CalendarView(selectedDate: $viewModel.selectedDate, viewModel: viewModel)

                    // Divider
                    Divider().padding(.horizontal)

                    // Dagkaart met accepted reserveringen
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(dayTitle(viewModel.selectedDate))
                                .font(.headline)
                            Spacer()
                            let count = viewModel.dayReservations.count
                            Text("\(count)")
                                .font(.caption.bold())
                                .foregroundColor(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.primaryGreen)
                                .clipShape(Capsule())
                        }
                        .padding(.horizontal)

                        if viewModel.isLoadingDay {
                            ProgressView("Laden…")
                                .frame(maxWidth: .infinity, minHeight: 80)
                        } else if viewModel.dayReservations.isEmpty {
                            Text("Geen lessen ingepland")
                                .foregroundColor(.secondary)
                                .frame(maxWidth: .infinity, minHeight: 80)
                        } else {
                            ScrollView {
                                VStack(spacing: 10) {
                                    ForEach(viewModel.dayReservations) { res in
                                        ReservationRow(reservation: res)
                                    }
                                }
                                .padding(.horizontal)
                                .padding(.top, 4)
                            }
                        }
                    }
                    .padding(.vertical, 8)

                    Spacer(minLength: 8)
                }
            }
            .navigationTitle("Planning")
            .task {
                // Laad tellingen voor de huidige maand en start met de geselecteerde dag
                await viewModel.loadMonthCounts(for: viewModel.selectedDate)
                viewModel.select(date: viewModel.selectedDate)
            }
            .onDisappear {
                viewModel.stopDayListener()
            }
        }
    }

    private func dayTitle(_ date: Date) -> String {
        let df = DateFormatter()
        df.locale = Locale.current
        df.dateFormat = "E d MMM"
        return df.string(from: date)
    }
}

// MARK: - Subview: ReservationRow
private struct ReservationRow: View {
    let reservation: Reservation

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            // Tijdbadge
            Text(reservation.timeSlot)
                .font(.subheadline.bold())
                .foregroundColor(.white)
                .padding(.vertical, 6)
                .padding(.horizontal, 10)
                .background(Color.primaryGreen)
                .clipShape(Capsule())

            VStack(alignment: .leading, spacing: 2) {
                Text(reservation.userName ?? "Onbekende leerling")
                    .font(.headline)
                    .foregroundColor(.primary)
                Text(reservation.date.formatted(date: .omitted, time: .shortened))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.05), radius: 3, x: 0, y: 2)
        )
    }
}

// MARK: - Thema kleur
private extension Color {
    static var primaryGreen: Color {
        Color(red: 0.12, green: 0.70, blue: 0.40)
    }
}

#Preview {
    PlanningView()
}
