import Foundation

/// Chu kỳ lặp lại của một khoản.
enum Cycle: String, Codable, CaseIterable, Identifiable {
    case once, monthly, quarterly, yearly

    var id: String { rawValue }

    var label: String {
        switch self {
        case .once: return "Một lần"
        case .monthly: return "Hàng tháng"
        case .quarterly: return "Mỗi 3 tháng"
        case .yearly: return "Hàng năm"
        }
    }

    /// Số tháng của một chu kỳ, 0 nếu không lặp lại.
    var months: Int {
        switch self {
        case .once: return 0
        case .monthly: return 1
        case .quarterly: return 3
        case .yearly: return 12
        }
    }
}

/// Các phép tính ngày, tách khỏi giao diện để dễ kiểm tra.
enum DueLogic {
    static func daysLeft(until due: Date, from now: Date, calendar: Calendar = .current) -> Int {
        calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: now),
            to: calendar.startOfDay(for: due)
        ).day ?? 0
    }

    /// Ngày đến hạn của kỳ kế tiếp. `anchorDay` là ngày trong tháng mà người dùng
    /// đã chọn, để khoản đến hạn ngày 31 không bị kẹt ở ngày 28 sau tháng 2.
    static func nextDue(after due: Date, cycle: Cycle, anchorDay: Int, calendar: Calendar = .current) -> Date? {
        guard cycle.months > 0 else { return nil }
        var parts = calendar.dateComponents([.year, .month], from: due)
        parts.day = 1
        guard let firstOfMonth = calendar.date(from: parts),
              let target = calendar.date(byAdding: .month, value: cycle.months, to: firstOfMonth),
              let days = calendar.range(of: .day, in: .month, for: target)
        else { return nil }
        return calendar.date(byAdding: .day, value: min(anchorDay, days.count) - 1, to: target)
    }

    /// Các thời điểm cần nhắc còn ở tương lai: trước hạn vài ngày và đúng ngày đến hạn.
    static func reminderDates(due: Date, daysBefore: Int, hour: Int = 9, now: Date, calendar: Calendar = .current) -> [Date] {
        Set([daysBefore, 0]).sorted(by: >).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: calendar.startOfDay(for: due)),
                  let time = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day),
                  time > now
            else { return nil }
            return time
        }
    }

    static func daysText(_ days: Int) -> String {
        if days < 0 { return "Quá hạn \(-days) ngày" }
        if days == 0 { return "Hôm nay" }
        if days == 1 { return "Ngày mai" }
        return "Còn \(days) ngày"
    }
}
