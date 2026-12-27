import SwiftData
import SwiftUI

struct BillListView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \Bill.dueDate) private var bills: [Bill]

    @State private var isAdding = false
    @State private var editing: Bill?
    @State private var notificationsDenied = false

    private var active: [Bill] { bills.filter { !$0.isDone } }
    private var overdue: [Bill] { active.filter { $0.daysLeft < 0 } }
    private var soon: [Bill] { active.filter { (0...7).contains($0.daysLeft) } }
    private var later: [Bill] { active.filter { $0.daysLeft > 7 } }
    private var done: [Bill] { bills.filter(\.isDone) }

    var body: some View {
        NavigationStack {
            List {
                if notificationsDenied {
                    Label("Thông báo đang tắt. Bật trong Cài đặt > Thông báo > Nhắc Hạn.", systemImage: "bell.slash")
                        .font(.footnote)
                        .foregroundStyle(.orange)
                }
                if !(overdue + soon).isEmpty {
                    LabeledContent("Cần trả trong 7 ngày tới") {
                        Text((overdue + soon).reduce(0) { $0 + $1.amount }.asVND).bold()
                    }
                }
                section("Quá hạn", overdue)
                section("7 ngày tới", soon)
                section("Sau đó", later)
                section("Đã xong", done)
            }
            .overlay {
                if bills.isEmpty {
                    ContentUnavailableView(
                        "Chưa có khoản nào",
                        systemImage: "calendar.badge.clock",
                        description: Text("Bấm dấu + để thêm khoản đầu tiên.")
                    )
                }
            }
            .navigationTitle("Nhắc Hạn")
            .toolbar {
                Button("Thêm", systemImage: "plus") { isAdding = true }
            }
            .sheet(isPresented: $isAdding, onDismiss: refresh) { BillFormView(bill: nil) }
            .sheet(item: $editing, onDismiss: refresh) { BillFormView(bill: $0) }
            .onChange(of: scenePhase, initial: true) { _, phase in
                if phase == .active { refresh() }
            }
        }
    }

    @ViewBuilder
    private func section(_ title: String, _ items: [Bill]) -> some View {
        if !items.isEmpty {
            Section(title) {
                ForEach(items) { bill in
                    Button { editing = bill } label: { BillRow(bill: bill) }
                        .buttonStyle(.plain)
                        .swipeActions(edge: .leading) {
                            if !bill.isDone {
                                Button("Đã trả", systemImage: "checkmark") {
                                    bill.markPaid()
                                    refresh()
                                }
                                .tint(.green)
                            }
                        }
                        .swipeActions(edge: .trailing) {
                            Button("Xóa", systemImage: "trash", role: .destructive) {
                                context.delete(bill)
                                refresh()
                            }
                        }
                }
            }
        }
    }

    private func refresh() {
        try? context.save()
        // Đọc lại từ kho dữ liệu vì @Query có thể chưa kịp cập nhật.
        let current = (try? context.fetch(FetchDescriptor<Bill>())) ?? []
        Reminders.reschedule(current)
        Task { notificationsDenied = await Reminders.isDenied() }
    }
}

private struct BillRow: View {
    let bill: Bill

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(bill.name).font(.headline)
                Text("\(bill.dueDate.formatted(.dateTime.day().month().year().locale(Locale(identifier: "vi_VN")))) · \(bill.cycle.label)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                if bill.amount > 0 { Text(bill.amount.asVND) }
                Text(bill.isDone ? "Đã xong" : DueLogic.daysText(bill.daysLeft))
                    .font(.caption)
                    .foregroundStyle(color)
            }
        }
        .contentShape(Rectangle())
    }

    private var color: Color {
        if bill.isDone { return .secondary }
        if bill.daysLeft < 0 { return .red }
        return bill.daysLeft <= 7 ? .orange : .secondary
    }
}
