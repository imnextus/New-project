import ARKit
import RealityKit
import SwiftUI
import UIKit
import simd

extension LiDARDeviceSupport {
    static var isARPlacementSupported: Bool {
        ARWorldTrackingConfiguration.isSupported
    }
}

enum LiDARPlacementTarget: String, CaseIterable, Identifiable {
    case wall
    case table
    case floor
    case ceiling

    var id: String { rawValue }

    var title: String {
        switch self {
        case .wall:
            "Wall"
        case .table:
            "Table"
        case .floor:
            "Floor"
        case .ceiling:
            "Ceiling"
        }
    }

    var systemImage: String {
        switch self {
        case .wall:
            "rectangle.portrait"
        case .table:
            "table.furniture.fill"
        case .floor:
            "square.grid.3x3.fill"
        case .ceiling:
            "lamp.ceiling.fill"
        }
    }

    var raycastAlignment: ARRaycastQuery.TargetAlignment {
        switch self {
        case .wall:
            .vertical
        case .table, .floor, .ceiling:
            .horizontal
        }
    }

    var fallbackYOffset: Float {
        switch self {
        case .wall:
            0
        case .table:
            -0.35
        case .floor:
            -0.85
        case .ceiling:
            0.8
        }
    }
}

struct ProductPlacementARView: UIViewRepresentable {
    let placements: [LiDARProductPlacement]
    let selectedProduct: LiDARProductCatalogItem
    let placementTarget: LiDARPlacementTarget
    let showsNetworkLinks: Bool
    let placementRequestID: Int
    let saveRequestID: Int
    let onProductPlaced: (LiDARProductCatalogItem, LiDARProductTransform) -> LiDARProductPlacement
    let onLayoutSaved: ([LiDARPlacementTransformUpdate]) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> ARView {
        let arView = ARView(frame: .zero, cameraMode: .ar, automaticallyConfigureSession: false)
        context.coordinator.configureSession(for: arView)
        return arView
    }

    func updateUIView(_ arView: ARView, context: Context) {
        context.coordinator.parent = self
        context.coordinator.syncPlacements(placements, in: arView)
        context.coordinator.refreshNetworkLinks(in: arView)

        if context.coordinator.lastPlacementRequestID != placementRequestID {
            context.coordinator.lastPlacementRequestID = placementRequestID
            context.coordinator.placeSelectedProduct(in: arView)
        }

        if context.coordinator.lastSaveRequestID != saveRequestID {
            context.coordinator.lastSaveRequestID = saveRequestID
            onLayoutSaved(context.coordinator.currentPlacementUpdates())
            context.coordinator.refreshNetworkLinks(in: arView)
        }
    }

    static func dismantleUIView(_ arView: ARView, coordinator: Coordinator) {
        coordinator.clearNetworkLinks(in: arView)
        arView.session.pause()
    }

    final class Coordinator: NSObject {
        var parent: ProductPlacementARView
        var lastPlacementRequestID: Int
        var lastSaveRequestID: Int
        private var entityRecords: [UUID: EntityRecord] = [:]
        private var networkLinkAnchors: [UUID: AnchorEntity] = [:]

        init(parent: ProductPlacementARView) {
            self.parent = parent
            self.lastPlacementRequestID = parent.placementRequestID
            self.lastSaveRequestID = parent.saveRequestID
            super.init()
        }

        func configureSession(for arView: ARView) {
            guard ARWorldTrackingConfiguration.isSupported else {
                return
            }

            let configuration = ARWorldTrackingConfiguration()
            configuration.planeDetection = [.horizontal, .vertical]
            configuration.environmentTexturing = .automatic

            if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
                configuration.sceneReconstruction = .mesh
                arView.environment.sceneUnderstanding.options.insert(.occlusion)
                arView.environment.sceneUnderstanding.options.insert(.collision)
                arView.debugOptions.insert(.showSceneUnderstanding)
            }

            arView.session.run(configuration)
        }

        func syncPlacements(_ placements: [LiDARProductPlacement], in arView: ARView) {
            let currentIDs = Set(placements.map(\.id))
            let removedIDs = entityRecords.keys.filter { !currentIDs.contains($0) }

            for placementID in removedIDs {
                guard let record = entityRecords[placementID] else {
                    continue
                }

                arView.scene.removeAnchor(record.anchor)
                entityRecords.removeValue(forKey: placementID)
            }

            for placement in placements where entityRecords[placement.id] == nil {
                addEntity(for: placement, in: arView)
            }

            refreshNetworkLinks(in: arView)
        }

        func placeSelectedProduct(in arView: ARView) {
            guard ARWorldTrackingConfiguration.isSupported else {
                return
            }

            let transform = placementTransform(in: arView)
            let placement = parent.onProductPlaced(parent.selectedProduct, transform)
            addEntity(for: placement, in: arView)
            refreshNetworkLinks(in: arView)
        }

        private func placementTransform(in arView: ARView) -> LiDARProductTransform {
            if let result = raycastResult(in: arView) {
                return LiDARProductTransform(
                    position: result.worldTransform.translation,
                    orientation: simd_quatf(angle: 0, axis: SIMD3<Float>(0, 1, 0)),
                    scale: SIMD3<Float>(1, 1, 1)
                )
            }

            return fallbackPlacementTransform(in: arView)
        }

        private func raycastResult(in arView: ARView) -> ARRaycastResult? {
            let targetPoint = CGPoint(x: arView.bounds.midX, y: arView.bounds.midY)
            let alignment = parent.placementTarget.raycastAlignment

            return arView.raycast(from: targetPoint, allowing: .existingPlaneInfinite, alignment: alignment).first
                ?? arView.raycast(from: targetPoint, allowing: .estimatedPlane, alignment: alignment).first
        }

        private func fallbackPlacementTransform(in arView: ARView) -> LiDARProductTransform {
            let cameraMatrix = arView.cameraTransform.matrix
            let cameraPosition = cameraMatrix.translation
            let cameraForward = -SIMD3<Float>(
                cameraMatrix.columns.2.x,
                cameraMatrix.columns.2.y,
                cameraMatrix.columns.2.z
            )
            let placementPosition = cameraPosition
                + simd_normalize(cameraForward) * 1.15
                + SIMD3<Float>(0, parent.placementTarget.fallbackYOffset, 0)

            return LiDARProductTransform(
                position: placementPosition,
                orientation: simd_quatf(angle: 0, axis: SIMD3<Float>(0, 1, 0)),
                scale: SIMD3<Float>(1, 1, 1)
            )
        }

        func currentPlacementUpdates() -> [LiDARPlacementTransformUpdate] {
            entityRecords.map { placementID, record in
                LiDARPlacementTransformUpdate(
                    placementID: placementID,
                    transform: LiDARProductTransform(
                        position: record.entity.position(relativeTo: nil),
                        orientation: record.entity.orientation(relativeTo: nil),
                        scale: record.entity.scale(relativeTo: nil)
                    )
                )
            }
        }

        private func addEntity(for placement: LiDARProductPlacement, in arView: ARView) {
            let anchor = AnchorEntity(world: placement.position)
            let mesh = MeshResource.generateBox(size: placement.dimensions, cornerRadius: 0.015)
            let shape = ShapeResource.generateBox(size: placement.dimensions)
            let material = SimpleMaterial(
                color: UIColor(productHex: placement.productColorHex),
                roughness: 0.35,
                isMetallic: false
            )
            let entity = ModelEntity(mesh: mesh, materials: [material], collisionShape: shape, mass: 0)
            entity.name = placement.id.uuidString
            entity.transform = Transform(
                scale: placement.scale,
                rotation: placement.orientation,
                translation: .zero
            )

            anchor.addChild(entity)
            arView.scene.addAnchor(anchor)
            arView.installGestures([.translation, .rotation, .scale], for: entity)
            entityRecords[placement.id] = EntityRecord(anchor: anchor, entity: entity)
        }

        func refreshNetworkLinks(in arView: ARView) {
            clearNetworkLinks(in: arView)

            guard parent.showsNetworkLinks else {
                return
            }

            guard
                let routerPlacement = parent.placements.first(where: \.isRouterPlacement),
                let routerRecord = entityRecords[routerPlacement.id]
            else {
                return
            }

            let routerPosition = routerRecord.entity.position(relativeTo: nil)

            for placement in parent.placements where placement.isNetworkLinkedDevicePlacement {
                guard let deviceRecord = entityRecords[placement.id] else {
                    continue
                }

                let devicePosition = deviceRecord.entity.position(relativeTo: nil)

                guard let linkAnchor = networkLinkAnchor(from: routerPosition, to: devicePosition) else {
                    continue
                }

                arView.scene.addAnchor(linkAnchor)
                networkLinkAnchors[placement.id] = linkAnchor
            }
        }

        func clearNetworkLinks(in arView: ARView) {
            for anchor in networkLinkAnchors.values {
                arView.scene.removeAnchor(anchor)
            }

            networkLinkAnchors.removeAll()
        }

        private func networkLinkAnchor(from start: SIMD3<Float>, to end: SIMD3<Float>) -> AnchorEntity? {
            let direction = end - start
            let length = simd_length(direction)

            guard length > 0.05 else {
                return nil
            }

            let midpoint = (start + end) / 2
            let rotation = simd_quatf(from: SIMD3<Float>(0, 0, 1), to: simd_normalize(direction))
            let anchor = AnchorEntity(world: midpoint)

            let glowMesh = MeshResource.generateBox(size: SIMD3<Float>(0.055, 0.055, length), cornerRadius: 0.018)
            let coreMesh = MeshResource.generateBox(size: SIMD3<Float>(0.014, 0.014, length), cornerRadius: 0.006)
            let glowMaterial = SimpleMaterial(
                color: UIColor(red: 0.42, green: 0.95, blue: 1.0, alpha: 0.22),
                roughness: 0,
                isMetallic: false
            )
            let coreMaterial = SimpleMaterial(
                color: UIColor(red: 0.67, green: 0.99, blue: 1.0, alpha: 0.94),
                roughness: 0,
                isMetallic: false
            )
            let glowEntity = ModelEntity(mesh: glowMesh, materials: [glowMaterial])
            let coreEntity = ModelEntity(mesh: coreMesh, materials: [coreMaterial])

            glowEntity.transform.rotation = rotation
            coreEntity.transform.rotation = rotation
            anchor.addChild(glowEntity)
            anchor.addChild(coreEntity)

            return anchor
        }
    }
}

private struct EntityRecord {
    let anchor: AnchorEntity
    let entity: ModelEntity
}

private extension LiDARProductPlacement {
    var dimensions: SIMD3<Float> {
        SIMD3<Float>(Float(width), Float(height), Float(depth))
    }

    var position: SIMD3<Float> {
        SIMD3<Float>(Float(positionX), Float(positionY), Float(positionZ))
    }

    var orientation: simd_quatf {
        simd_quatf(
            ix: Float(orientationX),
            iy: Float(orientationY),
            iz: Float(orientationZ),
            r: Float(orientationW)
        )
    }

    var scale: SIMD3<Float> {
        SIMD3<Float>(Float(scaleX), Float(scaleY), Float(scaleZ))
    }
}

private extension simd_float4x4 {
    var translation: SIMD3<Float> {
        SIMD3<Float>(columns.3.x, columns.3.y, columns.3.z)
    }
}

private extension UIColor {
    convenience init(productHex: String) {
        let sanitizedHex = productHex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var rgbValue: UInt64 = 0
        Scanner(string: sanitizedHex).scanHexInt64(&rgbValue)

        let red = CGFloat((rgbValue & 0xFF0000) >> 16) / 255
        let green = CGFloat((rgbValue & 0x00FF00) >> 8) / 255
        let blue = CGFloat(rgbValue & 0x0000FF) / 255

        self.init(red: red, green: green, blue: blue, alpha: 0.92)
    }
}
