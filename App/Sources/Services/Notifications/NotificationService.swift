import Foundation
import UserNotifications
import UIKit

struct ReminderTime: Equatable, Sendable {
    var hour: Int
    var minute: Int
}

protocol NotificationService: Sendable {
    /// Asks only the first time. Returns whether notifications are allowed.
    func requestPermission() async throws -> Bool
    func isAuthorized() async -> Bool
    func scheduleDailyReminder(at time: ReminderTime, title: String, body: String) async throws
    func cancelDailyReminder() async
    /// Starts APNs registration; the token arrives in AppDelegate.
    func registerForPush() async
}

struct SystemNotificationService: NotificationService {
    private static let reminderID = "daily-reminder"
    private var center: UNUserNotificationCenter { .current() }

    func requestPermission() async throws -> Bool {
        try await center.requestAuthorization(options: [.alert, .sound, .badge])
    }

    func isAuthorized() async -> Bool {
        await center.notificationSettings().authorizationStatus == .authorized
    }

    func scheduleDailyReminder(at time: ReminderTime, title: String, body: String) async throws {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: DateComponents(hour: time.hour, minute: time.minute), repeats: true)
        try await center.add(UNNotificationRequest(identifier: Self.reminderID, content: content, trigger: trigger))
    }

    func cancelDailyReminder() async {
        center.removePendingNotificationRequests(withIdentifiers: [Self.reminderID])
    }

    func registerForPush() async {
        await UIApplication.shared.registerForRemoteNotifications()
    }
}

actor DemoNotificationService: NotificationService {
    private(set) var reminder: ReminderTime?

    func requestPermission() -> Bool { true }
    func isAuthorized() -> Bool { false }
    func scheduleDailyReminder(at time: ReminderTime, title: String, body: String) { reminder = time }
    func cancelDailyReminder() { reminder = nil }
    func registerForPush() {}
}
