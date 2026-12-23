import SwiftUI
import WidgetKit

@main
struct DailyDotsApp: App {
    var body: some Scene {
        WindowGroup {
            PlannerView()
                .frame(minWidth: 580, minHeight: 420)
        }
    }
}

struct PlannerView: View {
    @Environment(\.scenePhase) private var scenePhase
    @FocusState private var taskInputFocused: Bool
    @State private var planner = Planner()
    @State private var loadError: String?
    @State private var writeError: String?
    @State private var tab = 0
    @State private var taskTitle = ""
    @State private var habitName = ""
    @State private var reminderTitle = ""
    @State private var reminderDay = 1

    var body: some View {
        TabView(selection: $tab) {
            TimelineView(.everyMinute) { context in
                today(context.date)
            }
            .tabItem { Label("Today", systemImage: "checkmark.circle") }.tag(0)
            HistoryView(planner: planner)
                .tabItem { Label("History", systemImage: "calendar") }.tag(1)
            reminders
                .tabItem { Label("Reminders", systemImage: "bell") }.tag(2)
        }
        .disabled(loadError != nil)
        .safeAreaInset(edge: .bottom) {
            if let loadError {
                HStack {
                    Text(loadError)
                    Button("Retry", action: reload)
                }
                .padding()
            } else if let writeError {
                Text(writeError).foregroundStyle(.red).padding()
            }
        }
        .task { reload() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { reload() }
        }
        .onOpenURL { url in
            if url.scheme == "dailydots" && url.host == "today" {
                tab = 0
                taskInputFocused = true
            }
        }
    }

    private func today(_ date: Date) -> some View {
        let calendar = Planner.calendar
        let key = Planner.dayKey(date, calendar: calendar)
        return List {
            Section("Habits") {
                HStack {
                    ForEach(planner.habits) { habit in
                        let checked = habit.checkIns.contains(key)
                        Button {
                            update { $0.toggleHabit(habit.id, on: Date()) }
                        } label: {
                            Label(habit.name, systemImage: checked ? "checkmark.circle.fill" : "circle")
                        }
                        .buttonStyle(.borderless)
                    }
                }
                HStack {
                    TextField("New habit", text: $habitName).onSubmit(addHabit)
                    Button("Add", action: addHabit)
                }
            }
            Section("To-do") {
                HStack {
                    TextField("New task", text: $taskTitle)
                        .focused($taskInputFocused)
                        .onSubmit(addTask)
                    Button("Add", action: addTask)
                }
                ForEach(planner.items(on: date)) { task in
                    Toggle(isOn: Binding(get: { task.done }, set: { _ in
                        update { $0.toggleTask(task.id) }
                    })) {
                        HStack {
                            Text(task.title).strikethrough(task.done)
                            if task.due < calendar.startOfDay(for: date) {
                                Text(task.due, format: .dateTime.month().day())
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .toggleStyle(.checkbox)
                }
            }
        }
    }

    private var reminders: some View {
        List {
            Section("Monthly reminders") {
                HStack {
                    TextField("Reminder title", text: $reminderTitle).onSubmit(addReminder)
                    Stepper("Day \(reminderDay)", value: $reminderDay, in: 1...31)
                    Button("Add", action: addReminder)
                }
                ForEach(planner.reminders) { reminder in
                    HStack {
                        Text(reminder.title)
                        Spacer()
                        Text("Day \(reminder.day)").foregroundStyle(.secondary)
                        Button("Remove", role: .destructive) {
                            update { $0.reminders.removeAll { $0.id == reminder.id } }
                        }
                    }
                }
            }
        }
    }

    private func addHabit() {
        let name = habitName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        if update({ $0.habits.append(Habit(name: name)) }) { habitName = "" }
    }

    private func addTask() {
        let title = taskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        if update({ $0.tasks.append(TaskItem(title: title, due: Date())) }) { taskTitle = "" }
    }

    private func addReminder() {
        let title = reminderTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        if update({ $0.reminders.append(MonthlyReminder(title: title, day: reminderDay, starts: Date())) }) {
            reminderTitle = ""
        }
    }

    private func reload() {
        do {
            planner = try PlannerStore.load()
            loadError = nil
        } catch {
            loadError = error.localizedDescription
        }
    }

    @discardableResult
    private func update(_ change: (inout Planner) -> Void) -> Bool {
        do {
            planner = try PlannerStore.update(change)
            writeError = nil
            WidgetCenter.shared.reloadAllTimelines()
            return true
        } catch {
            writeError = error.localizedDescription
            return false
        }
    }
}
