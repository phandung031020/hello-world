import SwiftData
import SwiftUI

struct BillFormView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    /// nil khi thêm mới.
    let bill: Bill?

    @State private var name: String
    @State private var amount: Int?
    @State private var dueDate: Date
    @State private var cycle: Cycle
    @State private var remindDaysBefore: Int
    @State private var note: String
    @State private var isDone: Bool

    init(bill: Bill?) {
        self.bill = bill
        _name = State(initialValue: bill?.name ?? "")
        _amount = State(initialValue: bill.flatMap { $0.amount > 0 ? $0.amount : nil })
        _dueDate = State(initialValue: bill?.dueDate ?? .now)
        _cycle = State(initialValue: bill?.cycle ?? .monthly)
        _remindDaysBefore = State(initialValue: bill?.remindDaysBefore ?? 3)
        _note = State(initialValue: bill?.note ?? "")
        _isDone = State(initialValue: bill?.isDone ?? false)
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Tên (ví dụ: Tiền điện)", text: $name)
                    TextField("Số tiền (không bắt buộc)", value: $amount, format: .number)
                        .keyboardType(.numberPad)
                }
                Section {
                    DatePicker("Ngày đến hạn", selection: $dueDate, displayedComponents: .date)
                    Picker("Lặp lại", selection: $cycle) {
                        ForEach(Cycle.allCases) { Text($0.label).tag($0) }
                    }
                    Picker("Nhắc trước", selection: $remindDaysBefore) {
                        Text("Chỉ đúng ngày").tag(0)
                        ForEach([1, 3, 7, 14, 30], id: \.self) { Text("\($0) ngày").tag($0) }
                    }
                } footer: {
                    Text("Nhắc lúc 9 giờ sáng, và nhắc lại vào đúng ngày đến hạn.")
                }
                Section {
                    TextField("Ghi chú", text: $note, axis: .vertical)
                    if bill?.isDone == true { Toggle("Đã xong", isOn: $isDone) }
                }
            }
            .navigationTitle(bill == nil ? "Thêm khoản" : "Sửa khoản")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") { Task { await save() } }
                        .disabled(trimmedName.isEmpty)
                }
            }
        }
    }

    private func save() async {
        let target = bill ?? Bill()
        // Chỉ đổi ngày neo khi người dùng đổi ngày, để khoản ngày 31 vẫn giữ ngày 31.
        if bill == nil || !Calendar.current.isDate(target.dueDate, inSameDayAs: dueDate) {
            target.anchorDay = Calendar.current.component(.day, from: dueDate)
        }
        target.name = trimmedName
        target.amount = max(0, amount ?? 0)
        target.dueDate = dueDate
        target.cycle = cycle
        target.remindDaysBefore = remindDaysBefore
        target.note = note
        target.isDone = isDone
        if bill == nil { context.insert(target) }
        try? context.save()
        dismiss()
        await Reminders.requestPermission()
        // Lần đầu, quyền có thể được cấp sau khi màn hình đã đóng.
        Reminders.reschedule((try? context.fetch(FetchDescriptor<Bill>())) ?? [])
    }
}
