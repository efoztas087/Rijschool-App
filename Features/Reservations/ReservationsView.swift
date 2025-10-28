import SwiftUI

struct ReservationsView: View {
    @StateObject var viewModel: ReservationsViewModel

    var body: some View {
        List {
            Section(header: Text("Reserveringen")) {
                if viewModel.items.isEmpty {
                    Text("Geen reserveringen.").foregroundColor(.secondary)
                } else {
                    ForEach(viewModel.items, id: \.self) { item in
                        Text(item)
                    }
                }
            }
        }
        .navigationTitle("Reserveringen")
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Uitloggen") { viewModel.logout() }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Maak reservering") { viewModel.addReservation() }
            }
        }
    }
}
