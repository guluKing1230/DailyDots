import Foundation

struct Habit: Codable, Identifiable {
    var id = UUID()
    var name: String
    var checkIns: Set<String> = []
}

struct TaskItem: Codable, Identifiable {
    var id = UUID().uuidString
    var title: String
    var due: Date
    var done = false
}

struct MonthlyReminder: Codable, Identifiable {
    var id = UUID()
    var title: String
    var day: Int
    var starts: Date
}

struct Planner: Codable {
    var habits = [Habit(name: "Exercise"), Habit(name: "Music")]
    var tasks: [TaskItem] = []
    var reminders: [MonthlyReminder] = []
    var completedReminders: Set<String> = []

    static func dayKey(_ date: Date, calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    static var calendar: Calendar { Calendar(identifier: .gregorian) }

    mutating func toggleHabit(_ id: UUID, on date: Date) {
        guard let index = habits.firstIndex(where: { $0.id == id }) else { return }
        let key = Self.dayKey(date, calendar: Self.calendar)
        if habits[index].checkIns.remove(key) == nil {
            habits[index].checkIns.insert(key)
        }
    }

    mutating func toggleTask(_ id: String) {
        if let index = tasks.firstIndex(where: { $0.id == id }) {
            tasks[index].done.toggle()
        } else if completedReminders.remove(id) == nil {
            completedReminders.insert(id)
        }
    }

    func items(on date: Date, calendar: Calendar = Self.calendar) -> [TaskItem] {
        let today = calendar.startOfDay(for: date)
        var items = tasks.filter {
            let due = calendar.startOfDay(for: $0.due)
            return due == today || (due < today && !$0.done)
        }
        for rule in reminders {
            guard (1...31).contains(rule.day),
                  let startMonth = calendar.dateInterval(of: .month, for: rule.starts)?.start else { continue }
            let firstDay = calendar.startOfDay(for: rule.starts)
            var month = startMonth
            while month <= today {
                guard let days = calendar.range(of: .day, in: .month, for: month),
                      let due = calendar.date(byAdding: .day, value: min(rule.day, days.count) - 1, to: month),
                      let nextMonth = calendar.date(byAdding: .month, value: 1, to: month) else { break }
                if due >= firstDay && due <= today {
                    let id = rule.id.uuidString + "/" + Self.dayKey(due, calendar: calendar)
                    let done = completedReminders.contains(id)
                    if !done || due == today {
                        items.append(TaskItem(id: id, title: rule.title, due: due, done: done))
                    }
                }
                month = nextMonth
            }
        }
        return items.sorted {
            if $0.done != $1.done { return !$0.done }
            if $0.due != $1.due { return $0.due < $1.due }
            return $0.id < $1.id
        }
    }
}
