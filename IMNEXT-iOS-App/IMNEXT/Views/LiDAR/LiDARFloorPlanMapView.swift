import SwiftUI
import simd

struct LiDARFloorPlanMapView: View {
    let scan: LiDARScan
    let showsNetworkLinks: Bool

    private let layout: LiDARFloorPlanLayout

    init(scan: LiDARScan, showsNetworkLinks: Bool) {
        self.scan = scan
        self.showsNetworkLinks = showsNetworkLinks
        self.layout = LiDARFloorPlanLayout.layout(for: scan)
    }

    private var placements: [LiDARProductPlacement] {
        scan.productPlacements.sorted { $0.createdAt < $1.createdAt }
    }

    private var routerPlacement: LiDARProductPlacement? {
        placements.first { $0.isRouterPlacement }
    }

    private var linkedDevicePlacements: [LiDARProductPlacement] {
        placements.filter { $0.isNetworkLinkedDevicePlacement }
    }

    var body: some View {
        GeometryReader { proxy in
            let mapper = FloorPlanMapper(
                baseBounds: layout.bounds,
                placements: placements,
                canvasSize: proxy.size,
                padding: 28
            )

            ZStack(alignment: .topLeading) {
                LinearGradient(
                    colors: [
                        Color.black,
                        Color(red: 0.04, green: 0.08, blue: 0.14),
                        Color(red: 0.07, green: 0.06, blue: 0.14)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                floorPlanGrid(mapper: mapper)

                ForEach(layout.rooms) { room in
                    FloorPlanRoomCard(room: room, rect: mapper.rect(for: room))
                }

                if showsNetworkLinks, let routerPlacement {
                    ForEach(linkedDevicePlacements) { placement in
                        NetworkLinkLine(
                            start: mapper.point(for: routerPlacement),
                            end: mapper.point(for: placement)
                        )
                    }
                }

                ForEach(placements) { placement in
                    FloorPlanPlacementMarker(
                        placement: placement,
                        point: mapper.point(for: placement),
                        size: mapper.markerSize(for: placement),
                        isRouter: placement.isRouterPlacement
                    )
                }

                floorPlanSummary
                    .padding(16)
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.26), radius: 18, x: 0, y: 10)
        }
    }

    private func floorPlanGrid(mapper: FloorPlanMapper) -> some View {
        Path { path in
            let horizontalCount = 9
            let verticalCount = 11

            for index in 0...horizontalCount {
                let progress = CGFloat(index) / CGFloat(horizontalCount)
                let y = mapper.drawingRect.minY + progress * mapper.drawingRect.height
                path.move(to: CGPoint(x: mapper.drawingRect.minX, y: y))
                path.addLine(to: CGPoint(x: mapper.drawingRect.maxX, y: y))
            }

            for index in 0...verticalCount {
                let progress = CGFloat(index) / CGFloat(verticalCount)
                let x = mapper.drawingRect.minX + progress * mapper.drawingRect.width
                path.move(to: CGPoint(x: x, y: mapper.drawingRect.minY))
                path.addLine(to: CGPoint(x: x, y: mapper.drawingRect.maxY))
            }
        }
        .stroke(Color.white.opacity(0.06), lineWidth: 1)
    }

    private var floorPlanSummary: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(layout.title)
                .font(.headline.weight(.semibold))
                .foregroundStyle(Color.white)

            Text(summaryText)
                .font(.caption)
                .foregroundStyle(Color.white.opacity(0.74))
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                FloorPlanLegendPill(
                    title: "Rooms",
                    value: "\(layout.rooms.count)",
                    tint: Color.white.opacity(0.12)
                )

                FloorPlanLegendPill(
                    title: "Items",
                    value: "\(placements.count)",
                    tint: Color.brandOrange.opacity(0.18)
                )

                FloorPlanLegendPill(
                    title: "Links",
                    value: showsNetworkLinks && routerPlacement != nil ? "\(linkedDevicePlacements.count)" : "0",
                    tint: Color.cyan.opacity(0.18)
                )
            }
        }
        .padding(14)
        .background(Color.black.opacity(0.36), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var summaryText: String {
        if routerPlacement == nil {
            return "Sample floor plan loaded. Place a Wi-Fi router in AR to show glowing network paths."
        }

        if !showsNetworkLinks {
            return "Network paths are hidden. Turn Router Links back on to visualize device coverage."
        }

        return "Glowing lines trace the saved path from the router to each placed smart home device."
    }
}

private struct FloorPlanRoomCard: View {
    let room: LiDARFloorPlanLayout.Room
    let rect: CGRect

    var body: some View {
        RoundedRectangle(cornerRadius: 20, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [
                        Color(productHex: room.tintHex).opacity(0.32),
                        Color.white.opacity(0.06)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay(alignment: .topLeading) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(room.name)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.white.opacity(0.9))

                    Text("Zone")
                        .font(.caption2)
                        .foregroundStyle(Color.white.opacity(0.5))
                }
                .padding(10)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            }
            .frame(width: rect.width, height: rect.height)
            .position(x: rect.midX, y: rect.midY)
    }
}

private struct FloorPlanPlacementMarker: View {
    let placement: LiDARProductPlacement
    let point: CGPoint
    let size: CGSize
    let isRouter: Bool

    private var catalogItem: LiDARProductCatalogItem {
        LiDARProductCatalogItem.item(for: placement)
    }

    var body: some View {
        VStack(spacing: 5) {
            ZStack {
                RoundedRectangle(cornerRadius: isRouter ? 16 : 12, style: .continuous)
                    .fill(Color(productHex: placement.productColorHex).opacity(isRouter ? 0.95 : 0.86))

                RoundedRectangle(cornerRadius: isRouter ? 16 : 12, style: .continuous)
                    .stroke(Color.white.opacity(0.22), lineWidth: 1)

                Image(systemName: catalogItem.systemImage)
                    .font(isRouter ? .body.weight(.bold) : .caption.weight(.bold))
                    .foregroundStyle(Color.white)
            }
            .frame(width: size.width, height: size.height)
            .shadow(color: Color(productHex: placement.productColorHex).opacity(isRouter ? 0.34 : 0.18), radius: isRouter ? 18 : 10, x: 0, y: 6)

            Text(placement.productName)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Color.white.opacity(0.88))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.black.opacity(0.34), in: Capsule())
                .fixedSize()
        }
        .position(point)
    }
}

private struct NetworkLinkLine: View {
    let start: CGPoint
    let end: CGPoint

    var body: some View {
        ZStack {
            Path { path in
                path.move(to: start)
                path.addLine(to: end)
            }
            .stroke(
                Color.cyan.opacity(0.18),
                style: StrokeStyle(lineWidth: 14, lineCap: .round, lineJoin: .round)
            )

            Path { path in
                path.move(to: start)
                path.addLine(to: end)
            }
            .stroke(
                Color(red: 0.48, green: 0.96, blue: 1).opacity(0.94),
                style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
            )
        }
    }
}

private struct FloorPlanLegendPill: View {
    let title: String
    let value: String
    let tint: Color

    var body: some View {
        HStack(spacing: 5) {
            Text(value)
                .font(.caption.weight(.bold))
                .foregroundStyle(Color.white)

            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Color.white.opacity(0.72))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(tint, in: Capsule())
    }
}

private struct FloorPlanMapper {
    let drawingRect: CGRect
    private let minX: Float
    private let maxX: Float
    private let minZ: Float
    private let maxZ: Float

    init(baseBounds: SIMD2<Float>, placements: [LiDARProductPlacement], canvasSize: CGSize, padding: CGFloat) {
        var minX = -baseBounds.x / 2
        var maxX = baseBounds.x / 2
        var minZ = -baseBounds.y / 2
        var maxZ = baseBounds.y / 2

        for placement in placements {
            let halfWidth = Float(placement.width) / 2
            let halfDepth = Float(placement.depth) / 2
            minX = min(minX, Float(placement.positionX) - halfWidth - 0.4)
            maxX = max(maxX, Float(placement.positionX) + halfWidth + 0.4)
            minZ = min(minZ, Float(placement.positionZ) - halfDepth - 0.4)
            maxZ = max(maxZ, Float(placement.positionZ) + halfDepth + 0.4)
        }

        self.minX = minX
        self.maxX = maxX
        self.minZ = minZ
        self.maxZ = maxZ

        let width = CGFloat(maxX - minX)
        let height = CGFloat(maxZ - minZ)
        let availableWidth = max(canvasSize.width - (padding * 2), 1)
        let availableHeight = max(canvasSize.height - (padding * 2), 1)
        let scale = min(availableWidth / width, availableHeight / height)
        let drawingSize = CGSize(width: width * scale, height: height * scale)
        let origin = CGPoint(
            x: (canvasSize.width - drawingSize.width) / 2,
            y: (canvasSize.height - drawingSize.height) / 2
        )

        drawingRect = CGRect(origin: origin, size: drawingSize)
    }

    func point(for placement: LiDARProductPlacement) -> CGPoint {
        point(x: Float(placement.positionX), z: Float(placement.positionZ))
    }

    func rect(for room: LiDARFloorPlanLayout.Room) -> CGRect {
        let center = point(x: room.center.x, z: room.center.y)
        let width = CGFloat(room.size.x) * drawingRect.width / CGFloat(maxX - minX)
        let height = CGFloat(room.size.y) * drawingRect.height / CGFloat(maxZ - minZ)

        return CGRect(
            x: center.x - (width / 2),
            y: center.y - (height / 2),
            width: width,
            height: height
        )
    }

    func markerSize(for placement: LiDARProductPlacement) -> CGSize {
        if placement.isRouterPlacement {
            return CGSize(width: 52, height: 38)
        }

        if placement.isFurniturePlacement {
            let width = max(36, CGFloat(placement.width) * drawingRect.width / CGFloat(maxX - minX))
            let height = max(24, CGFloat(placement.depth) * drawingRect.height / CGFloat(maxZ - minZ))
            return CGSize(width: min(width, 120), height: min(height, 78))
        }

        return CGSize(width: 30, height: 30)
    }

    private func point(x: Float, z: Float) -> CGPoint {
        let normalizedX = CGFloat((x - minX) / (maxX - minX))
        let normalizedZ = CGFloat((z - minZ) / (maxZ - minZ))

        return CGPoint(
            x: drawingRect.minX + normalizedX * drawingRect.width,
            y: drawingRect.maxY - normalizedZ * drawingRect.height
        )
    }
}
