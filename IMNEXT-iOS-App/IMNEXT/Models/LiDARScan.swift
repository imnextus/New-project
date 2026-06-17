import Foundation
import SwiftData

@Model
final class LiDARScan {
    var id: UUID
    var title: String
    var clientName: String
    var clientAddress: String
    var roomName: String
    var roomSectionsText: String?
    var notes: String
    var wallCount: Int
    var doorCount: Int
    var windowCount: Int
    var openingCount: Int
    var floorCount: Int
    var detectedObjectCount: Int
    var capturedRoomData: Data?
    var capturedAt: Date?
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .cascade, inverse: \LiDARProductPlacement.scan)
    var productPlacements: [LiDARProductPlacement] = []

    init(
        id: UUID = UUID(),
        title: String,
        clientName: String,
        clientAddress: String = "",
        roomName: String = "Main Room",
        roomSectionsText: String? = nil,
        notes: String = "",
        wallCount: Int = 0,
        doorCount: Int = 0,
        windowCount: Int = 0,
        openingCount: Int = 0,
        floorCount: Int = 0,
        detectedObjectCount: Int = 0,
        capturedRoomData: Data? = nil,
        capturedAt: Date? = nil,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.clientName = clientName
        self.clientAddress = clientAddress
        self.roomName = roomName
        self.roomSectionsText = roomSectionsText
        self.notes = notes
        self.wallCount = wallCount
        self.doorCount = doorCount
        self.windowCount = windowCount
        self.openingCount = openingCount
        self.floorCount = floorCount
        self.detectedObjectCount = detectedObjectCount
        self.capturedRoomData = capturedRoomData
        self.capturedAt = capturedAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var hasCapturedRoom: Bool {
        capturedAt != nil
    }

    var canExportRoomModel: Bool {
        capturedRoomData != nil
    }

    var placedProductCount: Int {
        productPlacements.count
    }

    var roomSections: [String] {
        get {
            let rawSections = roomSectionsText ?? ""

            return rawSections
                .split(whereSeparator: \.isNewline)
                .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
        }
        set {
            roomSectionsText = newValue
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
                .joined(separator: "\n")
        }
    }

    var roomSectionSummary: String {
        let sections = roomSections

        guard !sections.isEmpty else {
            return "Whole Home"
        }

        if sections.count == 1 {
            return sections[0]
        }

        return "\(sections.count) room sections"
    }
}

@Model
final class LiDARProductPlacement {
    var id: UUID
    var productName: String
    var productCategory: String
    var productColorHex: String
    var width: Double
    var height: Double
    var depth: Double
    var positionX: Double
    var positionY: Double
    var positionZ: Double
    var orientationX: Double
    var orientationY: Double
    var orientationZ: Double
    var orientationW: Double
    var scaleX: Double
    var scaleY: Double
    var scaleZ: Double
    var notes: String
    var createdAt: Date
    var updatedAt: Date
    var scan: LiDARScan?

    init(
        id: UUID = UUID(),
        productName: String,
        productCategory: String,
        productColorHex: String,
        width: Double,
        height: Double,
        depth: Double,
        positionX: Double,
        positionY: Double,
        positionZ: Double,
        orientationX: Double = 0,
        orientationY: Double = 0,
        orientationZ: Double = 0,
        orientationW: Double = 1,
        scaleX: Double = 1,
        scaleY: Double = 1,
        scaleZ: Double = 1,
        notes: String = "",
        createdAt: Date = .now,
        updatedAt: Date = .now,
        scan: LiDARScan? = nil
    ) {
        self.id = id
        self.productName = productName
        self.productCategory = productCategory
        self.productColorHex = productColorHex
        self.width = width
        self.height = height
        self.depth = depth
        self.positionX = positionX
        self.positionY = positionY
        self.positionZ = positionZ
        self.orientationX = orientationX
        self.orientationY = orientationY
        self.orientationZ = orientationZ
        self.orientationW = orientationW
        self.scaleX = scaleX
        self.scaleY = scaleY
        self.scaleZ = scaleZ
        self.notes = notes
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.scan = scan
    }
}
