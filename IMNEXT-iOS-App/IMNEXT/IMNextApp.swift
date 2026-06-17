import SwiftUI
import SwiftData

@main
struct IMNextApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [Client.self, SmartHomeDevice.self, StaffMember.self, TaskItem.self, GoalItem.self, LiDARScan.self, LiDARProductPlacement.self])
    }
}
