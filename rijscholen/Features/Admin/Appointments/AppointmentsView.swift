//
//  AppointmentsView.swift
//  rijscholen
//
//  Created by Efe Oztas on 16/10/2025.
//

import SwiftUI
import Combine

struct AppointmentsView: View {
    @StateObject private var viewModel = AppointmentsViewModel()

    var body: some View {
        NavigationStack {
            ZStack {
                List(viewModel.reservations) { res in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(res.userName ?? "Onbekend")
                            .font(.headline)

                        Text("\(res.date.formatted(date: .abbreviated, time: .omitted)) – \(res.timeSlot)")
                            .font(.subheadline)

                        // Status-badge met kleur
                        StatusBadge(status: res.status)

                        HStack {
                            Button {
                                Task { await viewModel.updateStatus(for: res, to: .accepted) }
                            } label: {
                                Label("Accepteren", systemImage: "checkmark.circle.fill")
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.green)

                            Button {
                                Task { await viewModel.updateStatus(for: res, to: .rejected) }
                            } label: {
                                Label("Weigeren", systemImage: "xmark.circle.fill")
                            }
                            .buttonStyle(.bordered)
                            .tint(.red)
                        }
                        .padding(.top, 4)
                    }
                    .padding(.vertical, 4)
                }
                .listStyle(.plain)

                // Error bovenop tonen
                if let error = viewModel.errorMessage {
                    VStack {
                        ErrorBanner(text: error)
                            .padding()
                        Spacer()
                    }
                    .transition(.opacity)
                }

                // Loading overlay
                if viewModel.isLoading {
                    Color.black.opacity(0.05)
                        .ignoresSafeArea()
                    ProgressView("Laden…")
                        .padding()
                        .background(Color.white)
                        .cornerRadius(12)
                        .shadow(radius: 4)
                }
            }
            .navigationTitle("Afspraken")
            .task {
                await viewModel.fetchPendingReservations()
            }
        }
    }
}

// MARK: - StatusBadge (kleur per status)
private struct StatusBadge: View {
    let status: BookingStatus

    var body: some View {
        Text(label)
            .font(.footnote.bold())
            .foregroundColor(color)
            .padding(.vertical, 6)
            .padding(.horizontal, 10)
            .background(color.opacity(0.12))
            .clipShape(Capsule())
            .accessibilityLabel(Text("Status: \(label)"))
    }

    private var label: String {
        switch status {
        case .pending:  return "Pending"
        case .accepted: return "Accepted"
        case .rejected: return "Rejected"
        }
    }

    private var color: Color {
        switch status {
        case .pending:  return .orange
        case .accepted: return .green
        case .rejected: return .red
        }
    }
}
