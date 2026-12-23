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

        PlannerPage {
            HStack(spacing: 16) {
                Picker("Period", selection: $yearly) {
                    Text("Month").tag(false)
                    Text("Year").tag(true)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 158)
                .onChange(of: yearly) { _, _ in offset = 0 }

                Spacer()

                Picker("Habit", selection: $selectedHabit) {
                    Text("All habits").tag(nil as UUID?)
                    ForEach(planner.habits) { habit in
                        Text(habit.name).tag(Optional(habit.id))
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .frame(maxWidth: 220)
            }

            PlannerCard {
                HStack {
                    Text(yearly ? start.formatted(.dateTime.year()) : start.formatted(.dateTime.month(.wide).year()))
                        .font(.title3.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button("Previous", systemImage: "chevron.left") { offset -= 1 }
                        .labelStyle(.iconOnly)
                        .help("Previous period")
                    Button("Next", systemImage: "chevron.right") { offset += 1 }
                        .labelStyle(.iconOnly)
                        .help("Next period")
                        .disabled(offset == 0)
                }
                Divider()

                if yearly {
                    ScrollView(.horizontal) {
                        VStack(alignment: .leading, spacing: 6) {
                            yearMonthLabels(start: start, count: days, leading: leadingCells)
                            LazyHGrid(rows: Array(repeating: GridItem(.fixed(12), spacing: 3), count: 7), spacing: 3) {
                                cells(start: start, count: days, leading: leadingCells, habits: habits, size: 12)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                } else {
                    LazyVGrid(columns: Array(repeating: GridItem(.fixed(40), spacing: 6), count: 7), spacing: 6) {
                        ForEach(0..<7) { index in
                            Text(calendar.shortWeekdaySymbols[(index + 1) % 7])
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.bottom, 4)
                        }
                        cells(start: start, count: days, leading: leadingCells, habits: habits, size: 40)
                    }
                    .frame(maxWidth: .infinity)
                }

                HStack(spacing: 5) {
                    Spacer()
                    Text("No check-ins")
                    ForEach(0...4, id: \.self) { matches in
                        RoundedRectangle(cornerRadius: 3)
                            .fill(heatColor(for: matches))
                            .frame(width: 12, height: 12)
                            .accessibilityHidden(true)
                    }
                    Text("More")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
    }

    private func yearMonthLabels(start: Date, count: Int, leading: Int) -> some View {
        let calendar = Planner.calendar
        let weekWidth: CGFloat = 15

        return HStack(spacing: 0) {
            ForEach(0..<12) { index in
                if let month = calendar.date(byAdding: .month, value: index, to: start),
                   let nextMonth = calendar.date(byAdding: .month, value: 1, to: month),
                   let firstDay = calendar.dateComponents([.day], from: start, to: month).day,
                   let nextDay = calendar.dateComponents([.day], from: start, to: nextMonth).day {
                    let firstWeek = (leading + firstDay) / 7
                    let nextWeek = index == 11 ? (leading + count + 6) / 7 : (leading + nextDay) / 7
                    Text(month, format: .dateTime.month(.abbreviated))
                        .frame(width: CGFloat(nextWeek - firstWeek) * weekWidth, alignment: .leading)
                }
            }
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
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
                RoundedRectangle(cornerRadius: yearly ? 3 : 8)
                    .fill(heatColor(for: matches))
                    .frame(width: size, height: size)
                    .overlay {
                        if !yearly {
                            Text(date, format: .dateTime.day())
                                .font(.caption.weight(.medium))
                                .foregroundStyle(matches >= 3 ? Color(nsColor: .controlBackgroundColor) : Color.primary)
                        }
                    }
                    .overlay {
                        if Planner.calendar.isDateInToday(date) {
                            RoundedRectangle(cornerRadius: yearly ? 3 : 8)
                                .strokeBorder(Color.accentColor, lineWidth: 1.5)
                        }
                    }
                    .help(description)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(description)
            }
        }
    }

    private func heatColor(for matches: Int) -> Color {
        matches == 0 ? Color.secondary.opacity(0.12) : Color.accentColor.opacity(min(0.95, 0.25 + Double(matches) / 5))
    }
}
