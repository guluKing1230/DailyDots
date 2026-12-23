import AppIntents
import SwiftUI
import WidgetKit

struct ToggleHabitIntent: AppIntent {
    static var title: LocalizedStringResource = "Toggle habit"
    @Parameter(title: "Habit ID") var id: String

    init() {}
    init(id: UUID) { self.id = id.uuidString }

    func perform() async throws -> some IntentResult {
        if let habitID = UUID(uuidString: id) {
            try PlannerStore.update { $0.toggleHabit(habitID, on: Date()) }
        }
        return .result()
    }
}

struct CompleteTaskIntent: AppIntent {
    static var title: LocalizedStringResource = "Complete task"
    @Parameter(title: "Task ID") var id: String

    init() {}
    init(id: String) { self.id = id }

    func perform() async throws -> some IntentResult {
        try PlannerStore.update {
            if $0.items(on: Date()).contains(where: { $0.id == id && !$0.done }) {
                $0.toggleTask(id)
            }
        }
        return .result()
    }
}

struct TodayEntry: TimelineEntry {
    let date: Date
    let planner: Planner?
}

struct TodayProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayEntry {
        TodayEntry(date: Date(), planner: Planner())
    }

    func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
        completion(TodayEntry(date: Date(), planner: context.isPreview ? Planner() : try? PlannerStore.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
        let now = Date()
        let tomorrow = Planner.calendar.dateInterval(of: .day, for: now)?.end ?? now.addingTimeInterval(3600)
        let planner = try? PlannerStore.load()
        let entries = [now, tomorrow].map { TodayEntry(date: $0, planner: planner) }
        let reload = Planner.calendar.dateInterval(of: .day, for: tomorrow)?.end ?? tomorrow.addingTimeInterval(3600)
        completion(Timeline(entries: entries, policy: .after(reload)))
    }
}

struct TodayWidgetView: View {
    let entry: TodayEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text("Today")
                    .font(.headline.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text(entry.date, format: .dateTime.weekday(.abbreviated).month(.abbreviated).day())
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let url = URL(string: "dailydots://today") {
                    Link(destination: url) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 19))
                            .foregroundStyle(Color.accentColor)
                            .widgetAccentable()
                    }
                    .accessibilityLabel("Add a task")
                }
            }

            Divider()

            if let planner = entry.planner {
                HStack(alignment: .top, spacing: 10) {
                    habits(planner)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Divider()
                    tasks(planner)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                Text("Open DailyDots to check shared storage.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private func habits(_ planner: Planner) -> some View {
        let day = Planner.dayKey(entry.date, calendar: Planner.calendar)
        let checkedCount = planner.habits.filter { $0.checkIns.contains(day) }.count

        return VStack(alignment: .leading, spacing: 4) {
            sectionHeading("Habits", systemImage: "circle.grid.3x3.fill",
                           detail: planner.habits.isEmpty ? nil : "\(checkedCount)/\(planner.habits.count)")
            if planner.habits.isEmpty {
                Text("No habits")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            ForEach(planner.habits.prefix(4)) { habit in
                let checked = habit.checkIns.contains(day)
                Button(intent: ToggleHabitIntent(id: habit.id)) {
                    HStack(spacing: 6) {
                        Image(systemName: checked ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 13))
                            .foregroundStyle(checked ? Color.accentColor : Color.secondary)
                            .widgetAccentable(checked)
                            .frame(width: 15)
                        Text(habit.name)
                            .font(.caption)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(habit.name)
                .accessibilityValue(checked ? "Checked in" : "Not checked in")
            }
        }
    }

    private func tasks(_ planner: Planner) -> some View {
        let pending = planner.items(on: entry.date).filter { !$0.done }

        return VStack(alignment: .leading, spacing: 4) {
            sectionHeading("To-do", systemImage: "checklist",
                           detail: pending.isEmpty ? nil : "\(pending.count) open")
            if pending.isEmpty {
                Text("No open tasks")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            ForEach(pending.prefix(3)) { task in
                Button(intent: CompleteTaskIntent(id: task.id)) {
                    HStack(spacing: 6) {
                        Image(systemName: "square")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .frame(width: 15)
                        Text(task.title)
                            .font(.caption)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Complete \(task.title)")
            }
        }
    }

    private func sectionHeading(_ title: String, systemImage: String, detail: String?) -> some View {
        HStack(spacing: 4) {
            Image(systemName: systemImage)
                .foregroundStyle(Color.accentColor)
                .widgetAccentable()
                .accessibilityHidden(true)
            Text(title)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            if let detail {
                Text(detail)
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .font(.caption.weight(.semibold))
        .lineLimit(1)
    }
}

@main
struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "DailyDots.Today", provider: TodayProvider()) { entry in
            TodayWidgetView(entry: entry)
        }
        .configurationDisplayName("DailyDots Today")
        .description("Check in to your habits and finish today’s tasks.")
        .supportedFamilies([.systemMedium])
    }
}
