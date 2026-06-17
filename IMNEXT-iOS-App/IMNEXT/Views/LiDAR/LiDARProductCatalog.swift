import SwiftUI
import simd

struct LiDARProductCatalogItem: Identifiable, Hashable {
    let id: String
    let name: String
    let category: String
    let systemImage: String
    let colorHex: String
    let dimensions: SIMD3<Float>

    init(
        id: String? = nil,
        name: String,
        category: String,
        systemImage: String,
        colorHex: String,
        dimensions: SIMD3<Float>
    ) {
        self.id = id ?? name
        self.name = name
        self.category = category
        self.systemImage = systemImage
        self.colorHex = colorHex
        self.dimensions = dimensions
    }

    var dimensionText: String {
        "\(Int(dimensions.x * 100)) x \(Int(dimensions.y * 100)) x \(Int(dimensions.z * 100)) cm"
    }

    var selectedForegroundColor: Color {
        let color = rgbComponents
        let brightness = (color.red * 299 + color.green * 587 + color.blue * 114) / 1000

        return brightness > 0.58 ? .black : .white
    }

    private var rgbComponents: (red: Double, green: Double, blue: Double) {
        let sanitizedHex = colorHex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var rgbValue: UInt64 = 0
        Scanner(string: sanitizedHex).scanHexInt64(&rgbValue)

        return (
            red: Double((rgbValue & 0xFF0000) >> 16) / 255,
            green: Double((rgbValue & 0x00FF00) >> 8) / 255,
            blue: Double(rgbValue & 0x0000FF) / 255
        )
    }
}

extension LiDARProductCatalogItem {
    static let catalog: [LiDARProductCatalogItem] = [
        LiDARProductCatalogItem(
            name: "Sectional Sofa",
            category: "Furniture",
            systemImage: "sofa.fill",
            colorHex: "#C2410C",
            dimensions: SIMD3<Float>(2.40, 0.84, 0.95)
        ),
        LiDARProductCatalogItem(
            name: "Coffee Table",
            category: "Furniture",
            systemImage: "table.furniture.fill",
            colorHex: "#92400E",
            dimensions: SIMD3<Float>(1.15, 0.44, 0.64)
        ),
        LiDARProductCatalogItem(
            name: "Media Console",
            category: "Furniture",
            systemImage: "tv.fill",
            colorHex: "#475569",
            dimensions: SIMD3<Float>(1.95, 0.60, 0.42)
        ),
        LiDARProductCatalogItem(
            name: "Dining Table",
            category: "Furniture",
            systemImage: "table.furniture.fill",
            colorHex: "#0F766E",
            dimensions: SIMD3<Float>(1.55, 0.76, 0.90)
        ),
        LiDARProductCatalogItem(
            name: "Video Doorbell",
            category: "Entry",
            systemImage: "bell.and.waves.left.and.right.fill",
            colorHex: "#F97316",
            dimensions: SIMD3<Float>(0.10, 0.18, 0.04)
        ),
        LiDARProductCatalogItem(
            name: "Wall Camera",
            category: "Security",
            systemImage: "video.fill",
            colorHex: "#2563EB",
            dimensions: SIMD3<Float>(0.12, 0.09, 0.09)
        ),
        LiDARProductCatalogItem(
            name: "Smart Lock",
            category: "Entry",
            systemImage: "lock.fill",
            colorHex: "#111827",
            dimensions: SIMD3<Float>(0.08, 0.16, 0.05)
        ),
        LiDARProductCatalogItem(
            name: "Thermostat",
            category: "Climate",
            systemImage: "thermometer.medium",
            colorHex: "#16A34A",
            dimensions: SIMD3<Float>(0.12, 0.12, 0.04)
        ),
        LiDARProductCatalogItem(
            name: "Motion Sensor",
            category: "Security",
            systemImage: "sensor.tag.radiowaves.forward.fill",
            colorHex: "#7C3AED",
            dimensions: SIMD3<Float>(0.07, 0.07, 0.04)
        ),
        LiDARProductCatalogItem(
            name: "Wi-Fi Router",
            category: "Network",
            systemImage: "wifi.router.fill",
            colorHex: "#0891B2",
            dimensions: SIMD3<Float>(0.24, 0.06, 0.18)
        ),
        LiDARProductCatalogItem(
            name: "Ceiling Access Point",
            category: "Network",
            systemImage: "dot.radiowaves.left.and.right",
            colorHex: "#0F766E",
            dimensions: SIMD3<Float>(0.18, 0.05, 0.18)
        ),
        LiDARProductCatalogItem(
            name: "Smart Speaker",
            category: "Audio",
            systemImage: "hifispeaker.fill",
            colorHex: "#DC2626",
            dimensions: SIMD3<Float>(0.12, 0.17, 0.12)
        ),
        LiDARProductCatalogItem(
            name: "Smart Display",
            category: "Control",
            systemImage: "display",
            colorHex: "#475569",
            dimensions: SIMD3<Float>(0.26, 0.17, 0.07)
        ),
        LiDARProductCatalogItem(
            name: "Light Strip",
            category: "Lighting",
            systemImage: "lightbulb.led.wide.fill",
            colorHex: "#EAB308",
            dimensions: SIMD3<Float>(0.70, 0.03, 0.03)
        )
    ]

    static func item(for device: SmartHomeDevice) -> LiDARProductCatalogItem {
        let cleanName = device.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanType = device.deviceType.trimmingCharacters(in: .whitespacesAndNewlines)
        let template = template(for: "\(cleanName) \(cleanType)")

        return LiDARProductCatalogItem(
            id: "client-device-\(cleanName)-\(device.createdAt.timeIntervalSince1970)",
            name: cleanName.isEmpty ? "Smart Device" : cleanName,
            category: cleanType.isEmpty ? template.category : cleanType,
            systemImage: template.systemImage,
            colorHex: template.colorHex,
            dimensions: template.dimensions
        )
    }

    static func item(for placement: LiDARProductPlacement) -> LiDARProductCatalogItem {
        item(named: placement.productName, category: placement.productCategory)
    }

    static func item(named name: String, category: String) -> LiDARProductCatalogItem {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCategory = category.trimmingCharacters(in: .whitespacesAndNewlines)
        let template = template(for: "\(cleanName) \(cleanCategory)")

        return LiDARProductCatalogItem(
            id: cleanName.isEmpty ? template.id : cleanName,
            name: cleanName.isEmpty ? template.name : cleanName,
            category: cleanCategory.isEmpty ? template.category : cleanCategory,
            systemImage: template.systemImage,
            colorHex: template.colorHex,
            dimensions: template.dimensions
        )
    }

    static func kind(forName name: String, category: String) -> LiDARFloorPlanPlacementKind {
        let normalizedText = "\(name) \(category)".lowercased()

        if normalizedText.contains("router") || normalizedText.contains("wi-fi") || normalizedText.contains("wifi") {
            return .router
        }

        if normalizedText.contains("furniture") ||
            normalizedText.contains("sofa") ||
            normalizedText.contains("couch") ||
            normalizedText.contains("coffee table") ||
            normalizedText.contains("dining table") ||
            normalizedText.contains("media console") ||
            normalizedText.contains("console") {
            return .furniture
        }

        return .smartDevice
    }

    private static func template(for itemText: String) -> LiDARProductCatalogItem {
        let normalizedText = itemText.lowercased()

        if normalizedText.contains("sectional") || normalizedText.contains("sofa") || normalizedText.contains("couch") {
            return catalogItem(named: "Sectional Sofa")
        } else if normalizedText.contains("coffee table") {
            return catalogItem(named: "Coffee Table")
        } else if normalizedText.contains("dining table") {
            return catalogItem(named: "Dining Table")
        } else if normalizedText.contains("media console") || normalizedText.contains("console") {
            return catalogItem(named: "Media Console")
        }

        if normalizedText.contains("doorbell") {
            return catalogItem(named: "Video Doorbell")
        } else if normalizedText.contains("camera") {
            return catalogItem(named: "Wall Camera")
        } else if normalizedText.contains("lock") {
            return catalogItem(named: "Smart Lock")
        } else if normalizedText.contains("thermostat") || normalizedText.contains("climate") {
            return catalogItem(named: "Thermostat")
        } else if normalizedText.contains("motion") || normalizedText.contains("sensor") {
            return catalogItem(named: "Motion Sensor")
        } else if normalizedText.contains("router") || normalizedText.contains("wi-fi") || normalizedText.contains("wifi") {
            return catalogItem(named: "Wi-Fi Router")
        } else if normalizedText.contains("access point") || normalizedText.contains("ap") {
            return catalogItem(named: "Ceiling Access Point")
        } else if normalizedText.contains("speaker") || normalizedText.contains("hub") {
            return catalogItem(named: "Smart Speaker")
        } else if normalizedText.contains("display") || normalizedText.contains("panel") {
            return catalogItem(named: "Smart Display")
        } else if normalizedText.contains("light") || normalizedText.contains("strip") {
            return catalogItem(named: "Light Strip")
        }

        return catalogItem(named: "Smart Display")
    }

    private static func catalogItem(named name: String) -> LiDARProductCatalogItem {
        catalog.first { $0.name == name } ?? catalog[0]
    }
}

struct LiDARProductTransform {
    let position: SIMD3<Float>
    let orientation: simd_quatf
    let scale: SIMD3<Float>
}

struct LiDARPlacementTransformUpdate {
    let placementID: UUID
    let transform: LiDARProductTransform
}

extension Color {
    init(productHex: String) {
        let sanitizedHex = productHex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var rgbValue: UInt64 = 0
        Scanner(string: sanitizedHex).scanHexInt64(&rgbValue)

        let red = Double((rgbValue & 0xFF0000) >> 16) / 255
        let green = Double((rgbValue & 0x00FF00) >> 8) / 255
        let blue = Double(rgbValue & 0x0000FF) / 255

        self.init(red: red, green: green, blue: blue)
    }
}
