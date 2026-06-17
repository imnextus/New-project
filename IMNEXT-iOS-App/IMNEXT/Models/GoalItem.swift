import Foundation
import SwiftData

@Model
final class GoalItem {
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

extension GoalItem {
    static var mockActiveGoals: [GoalItem] {
        [
            GoalItem(title: "Finish Pacific Gate client organization", notes: "Keep every Pacific Gate client grouped by floor."),
            GoalItem(title: "Build a repeatable HomeKit install flow", notes: "Make setup consistent from client to client."),
            GoalItem(title: "Improve smart home handoff quality", notes: "Leave each client with clear Home app guidance."),
            GoalItem(title: "Complete Floor 9 installs", notes: "Finish both Floor 9 Pacific Gate client setups."),
            GoalItem(title: "Complete Floor 14 installs", notes: "Finish both Floor 14 Pacific Gate client setups."),
            GoalItem(title: "Complete Floor 21 installs", notes: "Finish both Floor 21 Pacific Gate client setups."),
            GoalItem(title: "Complete Floor 32 installs", notes: "Finish both Floor 32 Pacific Gate client setups."),
            GoalItem(title: "Complete Floor 38 installs", notes: "Finish both Floor 38 Pacific Gate client setups."),
            GoalItem(title: "Standardize client notes", notes: "Use consistent install notes, network notes, and handoff notes."),
            GoalItem(title: "Validate HomeKit on device", notes: "Test HomeKit access on the real iPhone, not only simulator."),
            GoalItem(title: "Build a clean installer dashboard", notes: "Surface clients, open tasks, and active goals clearly."),
            GoalItem(title: "Document preferred device names", notes: "Use simple names clients can recognize in the Home app."),
            GoalItem(title: "Prepare Pacific Gate expansion list", notes: "Track future floors and new clients as they are added.")
        ]
    }
}
