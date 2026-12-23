import SwiftUI

struct HistoryView: View {
    let planner: Planner
    @State private var yearly = false
    @State private var selectedHabit: UUID?
    @State private var offset = 0

    var body: some View {
        let calendar = Planner.calendar
        let component: Calendar.Component = yearly ? .year : .month
        let reference = calendar.date(byAdding: component, value: offset, to: Date()) ?? Date()
        let start = calendar.dateInterval(of: component, for: reference)?.start ?? reference
        let days = calendar.range(of: .day, in: component, for: reference)?.count ?? 0
        let leadingCells = (calendar.component(.weekday, from: start) + 5) % 7
        let habits = planner.habits.filter { selectedHabit == nil || $0.id == selectedHabit }

        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Picker("Period", selection: $yearly) {
                    Text("Month").tag(false)
                    Text("Year").tag(true)
                }
                .pickerStyle(.segmented)
                .onChange(of: yearly) { _, _ in offset = 0 }
                Picker("Habit", selection: $selectedHabit) {
                    Text("All habits").tag(nil as UUID?)
                    ForEach(planner.habits) { habit in
                        Text(habit.name).tag(Optional(habit.id))
                    }
                }
            }
            HStack {
                Button("Previous", systemImage: "chevron.left") { offset -= 1 }.labelStyle(.iconOnly)
                Text(yearly ? start.formatted(.dateTime.year()) : start.formatted(.dateTime.month(.wide).year()))
                    .font(.headline)
                Button("Next", systemImage: "chevron.right") { offset += 1 }.labelStyle(.iconOnly)
                    .disabled(offset == 0)
            }
            ScrollView([.horizontal, .vertical]) {
                if yearly {
                    LazyHGrid(rows: Array(repeating: GridItem(.fixed(11), spacing: 3), count: 7), spacing: 3) {
                        cells(start: start, count: days, leading: leadingCells, habits: habits, size: 11)
                    }
                } else {
                    LazyVGrid(columns: Array(repeating: GridItem(.fixed(32), spacing: 5), count: 7), spacing: 5) {
                        cells(start: start, count: days, leading: leadingCells, habits: habits, size: 32)
                    }
                }
            }
        }
        .padding()
    }

    @ViewBuilder
    private func cells(start: Date, count: Int, leading: Int, habits: [Habit], size: CGFloat) -> some View {
        ForEach(0..<(leading + count), id: \.self) { index in
            if index < leading {
                Color.clear.frame(width: size, height: size).accessibilityHidden(true)
            } else if let date = Planner.calendar.date(byAdding: .day, value: index - leading, to: start) {
                let key = Planner.dayKey(date, calendar: Planner.calendar)
                let matches = habits.filter { $0.checkIns.contains(key) }.count
                let description = "\(date.formatted(date: .abbreviated, time: .omitted)), \(matches) check-ins"
                RoundedRectangle(cornerRadius: 3)
                    .fill(matches == 0 ? Color.secondary.opacity(0.15) : Color.green.opacity(min(1, 0.4 + Double(matches) / 5)))
                    .frame(width: size, height: size)
                    .overlay { if !yearly { Text(date, format: .dateTime.day()).font(.caption) } }
                    .help(description)
                    .accessibilityLabel(description)
            }
        }
    }
}
