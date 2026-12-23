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
    @State private var habitToDelete: Habit?
    @State private var showingHabitDeletion = false
    @State private var oneTimeTitle = ""
    @State private var reminderDate = Planner.calendar.startOfDay(for: Date())
    @State private var monthlyTitle = ""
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
        .task {
            reload()
            if loadError == nil {
                WidgetCenter.shared.reloadAllTimelines()
            }
        }
        .alert("Delete habit?", isPresented: $showingHabitDeletion, presenting: habitToDelete) { habit in
            Button("Delete", role: .destructive) {
                update { $0.habits.removeAll { $0.id == habit.id } }
            }
            Button("Cancel", role: .cancel) {}
        } message: { habit in
            Text("This removes \(habit.name) and its check-in history.")
        }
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
        let tasks = planner.items(on: date)
        let completedHabits = planner.habits.filter { $0.checkIns.contains(key) }.count
        let completedTasks = tasks.filter(\.done).count

        return PlannerPage {
            Text(date, format: .dateTime.weekday(.wide).month(.wide).day())
                .font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)

            PlannerCard {
                PlannerSectionHeading(
                    title: "Habits",
                    systemImage: "circle.grid.3x3.fill",
                    detail: planner.habits.isEmpty ? nil : "\(completedHabits) of \(planner.habits.count) checked in"
                )
                HStack(spacing: 10) {
                    TextField("New habit", text: $habitName)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit(addHabit)
                    addButton(title: habitName, action: addHabit)
                }
                ForEach(planner.habits) { habit in
                    let checked = habit.checkIns.contains(key)
                    Divider()
                    HStack {
                        Button {
                            update { $0.toggleHabit(habit.id, on: Date()) }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: checked ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 17))
                                    .foregroundStyle(checked ? Color.accentColor : Color.secondary)
                                    .frame(width: 20)
                                Text(habit.name)
                                    .foregroundStyle(.primary)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(habit.name)
                        .accessibilityValue(checked ? "Checked in" : "Not checked in")
                        Spacer()
                        deleteButton(habit.name) {
                            habitToDelete = habit
                            showingHabitDeletion = true
                        }
                    }
                    .padding(.vertical, 2)
                }
            }

            PlannerCard {
                PlannerSectionHeading(
                    title: "To-do",
                    systemImage: "checklist",
                    detail: tasks.isEmpty ? nil : "\(completedTasks) of \(tasks.count) done"
                )
                HStack(spacing: 10) {
                    TextField("New task", text: $taskTitle)
                        .textFieldStyle(.roundedBorder)
                        .focused($taskInputFocused)
                        .onSubmit(addTask)
                    addButton(title: taskTitle, action: addTask)
                }
                ForEach(tasks) { task in
                    Divider()
                    HStack {
                        Toggle(isOn: Binding(get: { task.done }, set: { _ in
                            update { $0.toggleTask(task.id) }
                        })) {
                            HStack {
                                Text(task.title)
                                    .strikethrough(task.done)
                                    .foregroundStyle(task.done ? Color.secondary : Color.primary)
                                if task.due < calendar.startOfDay(for: date) {
                                    Text("Due \(task.due.formatted(.dateTime.month(.abbreviated).day()))")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                        .toggleStyle(.checkbox)
                        Spacer()
                        deleteButton(task.title) {
                            update { $0.deleteTask(task.id, on: Date()) }
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    private var reminders: some View {
        PlannerPage {
            PlannerCard {
                PlannerSectionHeading(title: "Repeats every month", systemImage: "repeat")
                reminderEditor(title: $monthlyTitle, scheduleLabel: "Day of month", action: addMonthlyReminder) {
                    Picker("Day of month", selection: $reminderDay) {
                        ForEach(1...31, id: \.self) { day in
                            Text(monthlyDay(day)).tag(day)
                        }
                    }
                    .pickerStyle(.menu)
                }

                ForEach(planner.reminders) { reminder in
                    Divider()
                    HStack {
                        Text(reminder.title)
                        Spacer()
                        Text("Every month on the \(monthlyDay(reminder.day))")
                            .foregroundStyle(.secondary)
                        deleteButton(reminder.title) {
                            update { $0.removeMonthlyReminder(reminder) }
                        }
                    }
                    .padding(.vertical, 2)
                }
            }

            PlannerCard {
                PlannerSectionHeading(title: "Happens once", systemImage: "calendar")
                reminderEditor(title: $oneTimeTitle, scheduleLabel: "Date", action: addOneTimeReminder) {
                    DatePicker("Date", selection: $reminderDate, displayedComponents: .date)
                        .datePickerStyle(.compact)
                        .fixedSize()
                }

                ForEach(planner.oneTimeReminders ?? []) { reminder in
                    Divider()
                    HStack {
                        Text(reminder.title)
                        Spacer()
                        if let date = Planner.calendar.date(from: reminder.date) {
                            Text(date, format: .dateTime.year().month(.abbreviated).day())
                                .foregroundStyle(.secondary)
                        }
                        deleteButton(reminder.title) {
                            update { $0.removeOneTimeReminder(reminder) }
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    private func reminderEditor<Schedule: View>(
        title: Binding<String>,
        scheduleLabel: String,
        action: @escaping () -> Void,
        @ViewBuilder schedule: () -> Schedule
    ) -> some View {
        HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Reminder title")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextField("Reminder title", text: title, prompt: Text(""))
                    .textFieldStyle(.roundedBorder)
                    .accessibilityLabel("Reminder title")
                    .onSubmit(action)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(scheduleLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                schedule()
                    .labelsHidden()
            }
            .frame(width: 150, alignment: .leading)

            addButton(title: title.wrappedValue, action: action)
        }
    }

    private func addButton(title: String, action: @escaping () -> Void) -> some View {
        Button("Add", action: action)
            .buttonStyle(.borderedProminent)
            .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }

    private func deleteButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(role: .destructive, action: action) {
            Image(systemName: "trash")
                .foregroundStyle(.secondary)
                .frame(width: 22, height: 22)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel("Delete \(title)")
        .help("Delete \(title)")
    }

    private func monthlyDay(_ day: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .ordinal
        return formatter.string(from: NSNumber(value: day)) ?? String(day)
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

    private func addOneTimeReminder() {
        let title = oneTimeTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        if update({ $0.addOneTimeReminder(title: title, on: reminderDate) }) {
            oneTimeTitle = ""
        }
    }

    private func addMonthlyReminder() {
        let title = monthlyTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        if update({ $0.reminders.append(MonthlyReminder(title: title, day: reminderDay, starts: Date())) }) {
            monthlyTitle = ""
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

struct PlannerPage<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                content
            }
            .frame(maxWidth: 840, alignment: .leading)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }
}

struct PlannerCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            content
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 14))
        .overlay {
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(Color.primary.opacity(0.09))
                .allowsHitTesting(false)
        }
    }
}

struct PlannerSectionHeading: View {
    let title: String
    let systemImage: String
    var detail: String? = nil

    var body: some View {
        HStack {
            Image(systemName: systemImage)
                .foregroundStyle(Color.accentColor)
                .accessibilityHidden(true)
            Text(title)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            if let detail {
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .font(.headline)
    }
}
