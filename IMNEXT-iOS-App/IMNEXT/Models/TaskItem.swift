import Foundation
import SwiftData

@Model
final class TaskItem {
    var title: String
    var notes: String
    var isComplete: Bool
    var createdAt: Date

    init(
        title: String,
        notes: String = "",
        isComplete: Bool = false,
        createdAt: Date = Date.now
    ) {
        self.title = title
        self.notes = notes
        self.isComplete = isComplete
        self.createdAt = createdAt
    }
}

extension TaskItem {
    static var mockOpenTasks: [TaskItem] {
        [
            TaskItem(title: "Confirm Pacific Gate lobby access", notes: "Verify entry instructions before the next install."),
            TaskItem(title: "Call Floor 9 clients", notes: "Confirm appointment windows for both Floor 9 units."),
            TaskItem(title: "Prep HomeKit setup package", notes: "Bring pairing notes, room checklist, and handoff steps."),
            TaskItem(title: "Review Wi-Fi details for Floor 14", notes: "Check network names and router models before arrival."),
            TaskItem(title: "Pack extra smart sensors", notes: "Add two extra contact sensors to the installer bag."),
            TaskItem(title: "Update Harbor View install notes", notes: "Add final placement notes from the last visit."),
            TaskItem(title: "Schedule Floor 21 walkthrough", notes: "Coordinate timing for two Pacific Gate residences."),
            TaskItem(title: "Test HomeKit permission flow", notes: "Run HomeKit setup on a real iPhone before client use."),
            TaskItem(title: "Organize device labels", notes: "Prepare labels for cameras, sensors, locks, and hubs."),
            TaskItem(title: "Confirm router cabinet access", notes: "Ask client about closet or panel access before install."),
            TaskItem(title: "Draft Pacific Gate handoff checklist", notes: "Keep the handoff simple and repeatable for each floor."),
            TaskItem(title: "Check Floor 32 signal plan", notes: "Confirm router placement and weak coverage areas."),
            TaskItem(title: "Follow up on Seaport Studio", notes: "Ask whether the client wants balcony coverage."),
            TaskItem(title: "Add device notes for Ballpark Condo", notes: "Record hallway router cabinet details."),
            TaskItem(title: "Prepare client profile updates", notes: "Make sure building and floor fields are complete."),
            TaskItem(title: "Verify smart lock compatibility", notes: "Check HomeKit support before recommending hardware."),
            TaskItem(title: "Build camera placement plan", notes: "Draft front door and living room options."),
            TaskItem(title: "Confirm elevator reservation", notes: "Pacific Gate may need building coordination for installs."),
            TaskItem(title: "Review active goals", notes: "Keep goals aligned with current client setup work."),
            TaskItem(title: "Create Floor 38 install route", notes: "Group same-floor installs to reduce setup time."),
            TaskItem(title: "Check install kit batteries", notes: "Charge tools and pack replacement batteries."),
            TaskItem(title: "Update dashboard test data", notes: "Confirm mock counts look right after seeding."),
            TaskItem(title: "Document HomeKit rooms", notes: "Use clear room names during client setup."),
            TaskItem(title: "Prepare next Pacific Gate client list", notes: "Decide which floor should be scheduled next.")
        ]
    }
}
