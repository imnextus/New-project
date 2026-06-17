import Foundation
import simd

enum LiDARFloorPlanPlacementKind {
    case furniture
    case router
    case smartDevice
}

struct LiDARFloorPlanLayout {
    struct Room: Identifiable {
        let id: String
        let name: String
        let center: SIMD2<Float>
        let size: SIMD2<Float>
        let tintHex: String
    }

    struct Object: Identifiable {
        let id: String
        let name: String
        let category: String
        let systemImage: String
        let colorHex: String
        let position: SIMD3<Float>
        let dimensions: SIMD3<Float>
        let placementTarget: LiDARPlacementTarget
        let kind: LiDARFloorPlanPlacementKind
        let notes: String
    }

    static let demoSeedDate = Date(timeIntervalSince1970: 1_700_000_000)
    static let demoScanName = "Demo Floor Plan"
    static let demoSeedNote = "IMNEXT demo floor plan"
    static let demo = LiDARFloorPlanLayout(
        title: "Sample Smart Home Layout",
        bounds: SIMD2<Float>(9.6, 7.2),
        rooms: [
            Room(
                id: "living-room",
                name: "Living Room",
                center: SIMD2<Float>(-1.45, 0.95),
                size: SIMD2<Float>(5.2, 4.2),
                tintHex: "#FEF3C7"
            ),
            Room(
                id: "kitchen",
                name: "Kitchen",
                center: SIMD2<Float>(2.45, 1.05),
                size: SIMD2<Float>(2.4, 4.0),
                tintHex: "#DBEAFE"
            ),
            Room(
                id: "hallway",
                name: "Hallway",
                center: SIMD2<Float>(0.2, -1.9),
                size: SIMD2<Float>(6.6, 1.5),
                tintHex: "#EDE9FE"
            ),
            Room(
                id: "entry",
                name: "Entry",
                center: SIMD2<Float>(-3.85, -1.95),
                size: SIMD2<Float>(1.3, 1.4),
                tintHex: "#DCFCE7"
            )
        ],
        objects: [
            Object(
                id: "sectional-sofa",
                name: "Sectional Sofa",
                category: "Furniture",
                systemImage: "sofa.fill",
                colorHex: "#C2410C",
                position: SIMD3<Float>(-1.95, 0.42, 1.4),
                dimensions: SIMD3<Float>(2.4, 0.84, 0.95),
                placementTarget: .floor,
                kind: .furniture,
                notes: "Sample living room anchor furniture."
            ),
            Object(
                id: "coffee-table",
                name: "Coffee Table",
                category: "Furniture",
                systemImage: "table.furniture.fill",
                colorHex: "#92400E",
                position: SIMD3<Float>(-1.2, 0.22, 0.25),
                dimensions: SIMD3<Float>(1.15, 0.44, 0.64),
                placementTarget: .floor,
                kind: .furniture,
                notes: "Sample coffee table for floor plan scale."
            ),
            Object(
                id: "media-console",
                name: "Media Console",
                category: "Furniture",
                systemImage: "tv.fill",
                colorHex: "#475569",
                position: SIMD3<Float>(-1.15, 0.30, -1.1),
                dimensions: SIMD3<Float>(1.95, 0.60, 0.42),
                placementTarget: .floor,
                kind: .furniture,
                notes: "Sample console for hub and router staging."
            ),
            Object(
                id: "dining-table",
                name: "Dining Table",
                category: "Furniture",
                systemImage: "table.furniture.fill",
                colorHex: "#0F766E",
                position: SIMD3<Float>(2.4, 0.38, 1.05),
                dimensions: SIMD3<Float>(1.55, 0.76, 0.9),
                placementTarget: .floor,
                kind: .furniture,
                notes: "Sample dining table to define the kitchen zone."
            ),
            Object(
                id: "wifi-router",
                name: "Living Room Wi-Fi Router",
                category: "Network",
                systemImage: "wifi.router.fill",
                colorHex: "#0891B2",
                position: SIMD3<Float>(-1.15, 0.66, -1.1),
                dimensions: SIMD3<Float>(0.24, 0.06, 0.18),
                placementTarget: .table,
                kind: .router,
                notes: "Primary router used for AR network path visualization."
            ),
            Object(
                id: "living-room-hub",
                name: "Living Room Hub",
                category: "Hub",
                systemImage: "hifispeaker.fill",
                colorHex: "#DC2626",
                position: SIMD3<Float>(-0.7, 0.70, -1.0),
                dimensions: SIMD3<Float>(0.12, 0.17, 0.12),
                placementTarget: .table,
                kind: .smartDevice,
                notes: "Sample central smart home hub."
            ),
            Object(
                id: "thermostat",
                name: "Thermostat",
                category: "Climate",
                systemImage: "thermometer.medium",
                colorHex: "#16A34A",
                position: SIMD3<Float>(2.75, 1.45, 0.55),
                dimensions: SIMD3<Float>(0.12, 0.12, 0.04),
                placementTarget: .wall,
                kind: .smartDevice,
                notes: "Sample thermostat near the kitchen wall."
            ),
            Object(
                id: "motion-sensor",
                name: "Hallway Motion Sensor",
                category: "Sensor",
                systemImage: "sensor.tag.radiowaves.forward.fill",
                colorHex: "#7C3AED",
                position: SIMD3<Float>(0.65, 2.0, -1.65),
                dimensions: SIMD3<Float>(0.07, 0.07, 0.04),
                placementTarget: .wall,
                kind: .smartDevice,
                notes: "Sample hallway motion sensor."
            ),
            Object(
                id: "front-door-camera",
                name: "Front Door Camera",
                category: "Camera",
                systemImage: "video.fill",
                colorHex: "#2563EB",
                position: SIMD3<Float>(-4.15, 2.05, -2.35),
                dimensions: SIMD3<Float>(0.12, 0.09, 0.09),
                placementTarget: .wall,
                kind: .smartDevice,
                notes: "Sample entry camera."
            ),
            Object(
                id: "front-door-lock",
                name: "Front Door Lock",
                category: "Lock",
                systemImage: "lock.fill",
                colorHex: "#111827",
                position: SIMD3<Float>(-4.0, 1.05, -2.75),
                dimensions: SIMD3<Float>(0.08, 0.16, 0.05),
                placementTarget: .wall,
                kind: .smartDevice,
                notes: "Sample smart lock near the entry door."
            )
        ]
    )

    let title: String
    let bounds: SIMD2<Float>
    let rooms: [Room]
    let objects: [Object]

    var roomSectionNames: [String] {
        rooms.map(\.name)
    }

    var seededWallCount: Int {
        9
    }

    var seededDoorCount: Int {
        2
    }

    var seededWindowCount: Int {
        3
    }

    var seededOpeningCount: Int {
        1
    }

    var seededFloorCount: Int {
        1
    }

    var seededDetectedObjectCount: Int {
        objects.count
    }

    static func layout(for scan: LiDARScan) -> LiDARFloorPlanLayout {
        _ = scan
        return .demo
    }

    func samplePlacements(for scan: LiDARScan) -> [LiDARProductPlacement] {
        objects.map { object in
            LiDARProductPlacement(
                productName: object.name,
                productCategory: object.category,
                productColorHex: object.colorHex,
                width: Double(object.dimensions.x),
                height: Double(object.dimensions.y),
                depth: Double(object.dimensions.z),
                positionX: Double(object.position.x),
                positionY: Double(object.position.y),
                positionZ: Double(object.position.z),
                notes: "\(Self.demoSeedNote). \(object.notes)",
                createdAt: Self.demoSeedDate,
                updatedAt: Self.demoSeedDate,
                scan: scan
            )
        }
    }
}

extension LiDARProductPlacement {
    var floorPlanKind: LiDARFloorPlanPlacementKind {
        LiDARProductCatalogItem.kind(forName: productName, category: productCategory)
    }

    var isRouterPlacement: Bool {
        floorPlanKind == .router
    }

    var isFurniturePlacement: Bool {
        floorPlanKind == .furniture
    }

    var isNetworkLinkedDevicePlacement: Bool {
        floorPlanKind == .smartDevice
    }
}
