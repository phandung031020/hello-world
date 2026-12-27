import Foundation
import UserNotifications

enum Reminders {
    /// iOS chỉ giữ tối đa 64 thông báo chờ cho mỗi app.
    private static let limit = 64

    static func requestPermission() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }

    static func isDenied() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    /// Đặt lại toàn bộ thông báo theo dữ liệu hiện tại.
    @MainActor
    static func reschedule(_ bills: [Bill]) {
        let calendar = Calendar.current
        var pending: [(date: Date, request: UNNotificationRequest)] = []

        for bill in bills where !bill.isDone {
            for date in DueLogic.reminderDates(due: bill.dueDate, daysBefore: bill.remindDaysBefore, now: .now) {
                let days = DueLogic.daysLeft(until: bill.dueDate, from: date)
                let content = UNMutableNotificationContent()
                content.title = bill.name
                content.body = days == 0 ? "Đến hạn hôm nay" : "Còn \(days) ngày nữa đến hạn"
                if bill.amount > 0 { content.body += " · \(bill.amount.asVND)" }
                content.sound = .default

                let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
                let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
                let id = "\(bill.id.uuidString)-\(days)"
                pending.append((date, UNNotificationRequest(identifier: id, content: content, trigger: trigger)))
            }
        }

        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        for item in pending.sorted(by: { $0.date < $1.date }).prefix(limit) {
            center.add(item.request)
        }
    }
}
