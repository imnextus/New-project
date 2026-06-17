import Foundation
import SwiftData

@Model
final class StaffMember {
    var name: String
    var role: String
    var notes: String
    var createdAt: Date

    init(
        name: String,
        role: String = "Staff",
        notes: String = "",
        createdAt: Date = Date.now
    ) {
        self.name = name
        self.role = role
        self.notes = notes
        self.createdAt = createdAt
    }
}

extension StaffMember {
    static var defaultStaff: [StaffMember] {
        [
            StaffMember(name: "Jonathan Osuna", role: "Owner"),
            StaffMember(name: "Jack Downey", role: "Staff")
        ]
    }
}
