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
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text("Today").font(.headline)
                Spacer()
                if let url = URL(string: "dailydots://today") {
                    Link(destination: url) { Image(systemName: "plus.circle") }
                        .accessibilityLabel("Add a task")
                }
            }
            if let planner = entry.planner {
                let day = Planner.dayKey(entry.date, calendar: Planner.calendar)
                HStack {
                    ForEach(planner.habits.prefix(4)) { habit in
                        let checked = habit.checkIns.contains(day)
                        Button(intent: ToggleHabitIntent(id: habit.id)) {
                            VStack(spacing: 2) {
                                Image(systemName: checked ? "checkmark.circle.fill" : "circle")
                                Text(habit.name).font(.caption2).lineLimit(1)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(habit.name)
                        .accessibilityValue(checked ? "Checked in" : "Unchecked")
                    }
                }
                let pending = planner.items(on: entry.date).filter { !$0.done }
                if pending.isEmpty {
                    Text("No open tasks").font(.caption).foregroundStyle(.secondary)
                }
                ForEach(pending.prefix(3)) { task in
                    Button(intent: CompleteTaskIntent(id: task.id)) {
                        Label(task.title, systemImage: "circle").lineLimit(1).font(.caption)
                    }
                    .buttonStyle(.plain)
                }
            } else {
                Text("Open DailyDots to check shared storage.").font(.caption)
            }
            Spacer(minLength: 0)
        }
        .containerBackground(.fill.tertiary, for: .widget)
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
