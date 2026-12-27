import SwiftData
import SwiftUI

@main
struct NhacHanApp: App {
    var body: some Scene {
        WindowGroup {
            BillListView()
                .environment(\.locale, Locale(identifier: "vi_VN"))
        }
        .modelContainer(for: Bill.self)
    }
}
