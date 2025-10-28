import SwiftUI

/// Bullet calendar in zwart/wit/groen.
/// - Toont een maandraster met dots (0..3) voor accepted reserveringen (via PlanningViewModel.bulletCount).
/// - Geselecteerde dag: groene cirkel met witte tekst.
/// - Dagen buiten de maand: grijs.
/// - Week start op maandag (Ma–Zo).
struct CalendarView: View {
    @Binding var selectedDate: Date
    @ObservedObject var viewModel: PlanningViewModel

    // Huidige zichtbare maand (we beginnen bij de maand van selectedDate)
    @State private var visibleMonth: Date

    // Init met default voor visibleMonth
    init(selectedDate: Binding<Date>, viewModel: PlanningViewModel) {
        self._selectedDate = selectedDate
        self.viewModel = viewModel
        self._visibleMonth = State(initialValue: Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: selectedDate.wrappedValue)) ?? Date())
    }

    var body: some View {
        VStack(spacing: 12) {
            header
            weekdaysHeader
            monthGrid
        }
        .onAppear {
            Task { await viewModel.loadMonthCounts(for: visibleMonth) }
        }
    }

    // MARK: - Header (maand navigatie)
    private var header: some View {
        HStack {
            Button {
                changeMonth(by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .foregroundColor(.primary)
            }

            Spacer()

            Text(monthYearTitle(for: visibleMonth))
                .font(.headline)
                .foregroundColor(.primary)

            Spacer()

            Button {
                changeMonth(by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .foregroundColor(.primary)
            }
        }
        .padding(.horizontal)
    }

    // MARK: - Weekdagen kop
    private var weekdaysHeader: some View {
        let symbols = ["Ma","Di","Wo","Do","Vr","Za","Zo"]
        return HStack {
            ForEach(symbols, id: \.self) { s in
                Text(s)
                    .font(.caption.bold())
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 8)
    }

    // MARK: - Maandraster
    private var monthGrid: some View {
        let days = daysForMonth(visibleMonth)
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 7), spacing: 8) {
            ForEach(days, id: \.self) { day in
                dayCell(for: day)
            }
        }
        .padding(.horizontal, 8)
    }

    // MARK: - Dagcel
    private func dayCell(for date: Date) -> some View {
        let cal = Calendar.current
        let isInMonth = cal.isDate(date, equalTo: visibleMonth, toGranularity: .month)
        let isSelected = cal.isDate(date, inSameDayAs: selectedDate)
        let isToday = cal.isDateInToday(date)
        let bullets = viewModel.bulletCount(for: date)

        return Button {
            guard isInMonth else { return }
            selectedDate = date
            viewModel.select(date: date)
        } label: {
            VStack(spacing: 4) {
                // Datum
                Text("\(cal.component(.day, from: date))")
                    .font(.subheadline.weight(isSelected ? .bold : .regular))
                    .foregroundColor(foregroundColor(isInMonth: isInMonth, isSelected: isSelected))
                    .frame(width: 32, height: 32)
                    .background(backgroundCircle(isSelected: isSelected))
                    .clipShape(Circle())
                    .overlay(
                        Circle()
                            .stroke(isToday && !isSelected ? Color.primary.opacity(0.2) : .clear, lineWidth: 1)
                    )

                // Bullets (0..3)
                HStack(spacing: 2) {
                    ForEach(0..<bullets, id: \.self) { _ in
                        Circle()
                            .fill(Color.primaryGreen)
                            .frame(width: 4, height: 4)
                    }
                }
                .frame(height: 6)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(.vertical, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isInMonth)
        .opacity(isInMonth ? 1.0 : 0.35)
    }

    // MARK: - Helpers

    private func monthYearTitle(for date: Date) -> String {
        let df = DateFormatter()
        df.locale = Locale.current
        df.dateFormat = "LLLL yyyy"
        return df.string(from: date).capitalized
    }

    private func changeMonth(by value: Int) {
        if let newMonth = Calendar.current.date(byAdding: .month, value: value, to: visibleMonth) {
            visibleMonth = newMonth
            Task { await viewModel.loadMonthCounts(for: visibleMonth) }
        }
    }

    private func daysForMonth(_ month: Date) -> [Date] {
        let cal = Calendar.current
        let startOfMonth = cal.date(from: cal.dateComponents([.year, .month], from: month))!
        let range = cal.range(of: .day, in: .month, for: startOfMonth)!

        // We willen een raster dat start op maandag (Ma) en eindigt op zondag (Zo).
        // Bepaal de weekdag-index (1=Zo, 2=Ma, ... 7=Za in Gregorian); we willen dat Ma=1.
        var days: [Date] = []

        // Voorloop lege dagen (vul vorige maand) zodat de eerste rij op maandag start.
        let firstWeekday = weekdayMondayFirst(for: startOfMonth) // 1..7 (Ma..Zo)
        let leading = firstWeekday - 1 // aantal cellen voor de 1e van de maand

        if leading > 0 {
            for i in stride(from: leading, to: 0, by: -1) {
                if let d = cal.date(byAdding: .day, value: -i, to: startOfMonth) {
                    days.append(d)
                }
            }
        }

        // Alle dagen van de maand
        for day in range {
            if let d = cal.date(byAdding: .day, value: day - 1, to: startOfMonth) {
                days.append(d)
            }
        }

        // Naloop tot we op zondag eindigen
        while weekdayMondayFirst(for: days.last ?? startOfMonth) != 7 {
            if let d = cal.date(byAdding: .day, value: 1, to: days.last ?? startOfMonth) {
                days.append(d)
            } else {
                break
            }
        }

        return days
    }

    /// Geeft 1..7 terug met maandag=1, ..., zondag=7
    private func weekdayMondayFirst(for date: Date) -> Int {
        let cal = Calendar.current
        let weekday = cal.component(.weekday, from: date) // 1=Zo,2=Ma,...7=Za
        // Converteer naar Ma=1..Zo=7
        return weekday == 1 ? 7 : weekday - 1
    }

    private func foregroundColor(isInMonth: Bool, isSelected: Bool) -> Color {
        if isSelected { return .white }
        return isInMonth ? .primary : .secondary
    }

    private func backgroundCircle(isSelected: Bool) -> Color {
        isSelected ? .primaryGreen : .clear
    }
}

// MARK: - Thema kleur
private extension Color {
    static var primaryGreen: Color {
        // Groene tint; pas gerust aan naar jouw merk-kleur.
        Color(red: 0.12, green: 0.70, blue: 0.40)
    }
}
