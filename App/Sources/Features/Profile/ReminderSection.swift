import SwiftUI

enum Reminder {
    static let defaultMinutes = 9 * 60

    static func schedule(minutes: Int, language: String, with notifications: any NotificationService) async throws {
        let bundle = AppLanguage.bundle(for: language)
        try await notifications.scheduleDailyReminder(
            at: ReminderTime(hour: minutes / 60, minute: minutes % 60),
            title: String(localized: "Daily reminder", bundle: bundle),
            body: String(localized: "Time to check in.", bundle: bundle))
    }
}

/// Example of a local notification. Apps replace the text and add their own schedules.
struct ReminderSection: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @AppStorage("reminderEnabled") private var enabled = false
    @AppStorage("reminderMinutes") private var minutes = Reminder.defaultMinutes
    @AppStorage(AppLanguage.key) private var language = ""
    @State private var denied = false
    @State private var action = ActionRunner()

    private var time: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
        } set: { date in
            let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
            minutes = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        }
    }

    var body: some View {
        Section("Notifications") {
            Toggle("Daily reminder", isOn: $enabled)
            if enabled {
                DatePicker("Time", selection: time, displayedComponents: .hourAndMinute)
            }
        }
        .onChange(of: enabled) { apply() }
        .onChange(of: minutes) { apply() }
        .actionState(action)
        .alert("Notifications are off", isPresented: $denied) {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
            }
            Button("Not now", role: .cancel) {}
        } message: {
            Text("Allow notifications in Settings to receive reminders.")
        }
    }

    private func apply() {
        action.run {
            let notifications = model.services.notifications
            guard enabled else {
                await notifications.cancelDailyReminder()
                return
            }
            guard try await model.enableNotifications() else {
                enabled = false
                denied = true
                return
            }
            try await Reminder.schedule(minutes: minutes, language: language, with: notifications)
        }
    }
}
