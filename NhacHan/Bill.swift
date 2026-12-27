import Foundation
import SwiftData

@Model
final class Bill {
    var id: UUID = UUID()
    var name: String = ""
    /// Số tiền (đồng), 0 nếu không có.
    var amount: Int = 0
    var dueDate: Date = Date()
    var anchorDay: Int = 1
    var cycleRaw: String = Cycle.monthly.rawValue
    var remindDaysBefore: Int = 3
    var note: String = ""
    var isDone: Bool = false

    init() {}

    var cycle: Cycle {
        get { Cycle(rawValue: cycleRaw) ?? .once }
        set { cycleRaw = newValue.rawValue }
    }

    var daysLeft: Int { DueLogic.daysLeft(until: dueDate, from: .now) }

    /// Chuyển sang kỳ kế tiếp, hoặc đánh dấu xong nếu chỉ có một lần.
    func markPaid() {
        if let next = DueLogic.nextDue(after: dueDate, cycle: cycle, anchorDay: anchorDay) {
            dueDate = next
        } else {
            isDone = true
        }
    }
}

extension Int {
    var asVND: String {
        formatted(.number.locale(Locale(identifier: "vi_VN"))) + " đ"
    }
}
