import Foundation
import SwiftData

@Model
final class SmartHomeDevice {
    var name: String
    var deviceType: String = ""
    var homeKitSetupCode: String = ""
    var notes: String = ""
    var createdAt: Date = Date.now
    var client: Client?

    init(
        name: String,
        deviceType: String = "",
        homeKitSetupCode: String = "",
        notes: String = "",
        createdAt: Date = .now,
        client: Client? = nil
    ) {
        self.name = name
        self.deviceType = deviceType
        self.homeKitSetupCode = homeKitSetupCode
        self.notes = notes
        self.createdAt = createdAt
        self.client = client
    }
}
