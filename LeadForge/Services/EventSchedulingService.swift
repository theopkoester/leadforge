import EventKit
import Foundation

enum EventSchedulingError: LocalizedError {
    case permissionDenied
    case missingCalendar
    case saveFailed(String)

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return "Calendar or Reminders access was denied. Enable it in System Settings to create reminders and meetings."
        case .missingCalendar:
            return "No default calendar or reminder list is available on this device."
        case .saveFailed(let message):
            return message.isEmpty ? "Could not save the calendar item." : message
        }
    }
}

@MainActor
final class EventSchedulingService {
    static let shared = EventSchedulingService()

    private let store = EKEventStore()

    func createReminder(title: String, notes: String, dueDate: Date) async throws -> String {
        let granted = try await requestReminderAccess()
        guard granted else { throw EventSchedulingError.permissionDenied }
        guard let calendar = store.defaultCalendarForNewReminders() else {
            throw EventSchedulingError.missingCalendar
        }

        let reminder = EKReminder(eventStore: store)
        reminder.title = title
        reminder.notes = notes
        reminder.calendar = calendar
        reminder.dueDateComponents = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: dueDate
        )

        do {
            try store.save(reminder, commit: true)
            return reminder.calendarItemIdentifier
        } catch {
            throw EventSchedulingError.saveFailed(error.localizedDescription)
        }
    }

    func incompleteReminderExists(identifier: String?, title: String) async throws -> Bool {
        let granted = try await requestReminderAccess()
        guard granted else { throw EventSchedulingError.permissionDenied }

        if let identifier, let existing = store.calendarItem(withIdentifier: identifier) as? EKReminder, !existing.isCompleted {
            return true
        }

        let calendars = store.calendars(for: .reminder)
        let predicate = store.predicateForIncompleteReminders(
            withDueDateStarting: nil,
            ending: nil,
            calendars: calendars
        )
        let reminders: [EKReminder] = await withCheckedContinuation { continuation in
            store.fetchReminders(matching: predicate) { items in
                continuation.resume(returning: items ?? [])
            }
        }
        return reminders.contains { $0.title == title && !$0.isCompleted }
    }

    func createMeeting(title: String, notes: String, startDate: Date, durationMinutes: Int = 30) async throws {
        let granted = try await requestCalendarAccess()
        guard granted else { throw EventSchedulingError.permissionDenied }
        guard let calendar = store.defaultCalendarForNewEvents else {
            throw EventSchedulingError.missingCalendar
        }

        let event = EKEvent(eventStore: store)
        event.title = title
        event.notes = notes
        event.calendar = calendar
        event.startDate = startDate
        event.endDate = startDate.addingTimeInterval(TimeInterval(durationMinutes * 60))

        do {
            try store.save(event, span: .thisEvent, commit: true)
        } catch {
            throw EventSchedulingError.saveFailed(error.localizedDescription)
        }
    }

    private func requestReminderAccess() async throws -> Bool {
        if #available(macOS 14.0, iOS 17.0, *) {
            return try await store.requestFullAccessToReminders()
        }
        return try await store.requestAccess(to: .reminder)
    }

    private func requestCalendarAccess() async throws -> Bool {
        if #available(macOS 14.0, iOS 17.0, *) {
            return try await store.requestFullAccessToEvents()
        }
        return try await store.requestAccess(to: .event)
    }
}
