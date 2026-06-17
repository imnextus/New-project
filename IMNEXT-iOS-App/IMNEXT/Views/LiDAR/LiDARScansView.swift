import RoomPlan
import SwiftData
import SwiftUI
import UIKit

struct LiDARScansView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \LiDARScan.updatedAt, order: .reverse) private var scans: [LiDARScan]
    @Query(sort: \Client.name) private var clients: [Client]

    @Binding var selectedClientName: String
    @State private var notes = ""
    @State private var activeScanLaunch: LiDARScanLaunch?

    init(selectedClientName: Binding<String> = .constant("")) {
        _selectedClientName = selectedClientName
    }

    var body: some View {
        NavigationStack {
            Group {
                if clients.isEmpty {
                    EmptyStateView(
                        systemImage: "house.badge.plus",
                        title: "No Client Homes",
                        message: "Add a client home before starting a LiDAR floor plan."
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background {
                        IMNEXTAppBackground()
                    }
                } else if let scan = selectedClientSavedFloorPlan {
                    LiDARScanWorkspaceView(scan: scan, showsCloseButton: false)
                } else if let selectedClient {
                    LiDARSetupView(
                        client: selectedClient,
                        notes: $notes,
                        draftScans: selectedClientDraftScans,
                        startScan: {
                            startScan(for: selectedClient)
                        },
                        openDraftScan: { scan in
                            activeScanLaunch = LiDARScanLaunch(scan: scan)
                        }
                    )
                }
            }
            .navigationTitle("AR / Floor Plan")
            .navigationBarTitleDisplayMode(.inline)
            .imnextNavigationBar()
        }
        .onAppear(perform: selectDefaultClientIfNeeded)
        .fullScreenCover(item: $activeScanLaunch) { launch in
            NavigationStack {
                LiDARScanWorkspaceView(
                    scan: launch.scan,
                    startsScanning: launch.startsScanning
                )
            }
        }
    }

    private var selectedClient: Client? {
        if let client = clients.first(where: { $0.name.normalizedForLiDARClient == selectedClientName.normalizedForLiDARClient }) {
            return client
        }

        return clients.first
    }

    private var selectedClientSavedFloorPlan: LiDARScan? {
        scansForSelectedClient.first { $0.isSavedFloorPlan }
    }

    private var selectedClientDraftScans: [LiDARScan] {
        scansForSelectedClient.filter { !$0.isSavedFloorPlan }
    }

    private var scansForSelectedClient: [LiDARScan] {
        guard let selectedClient else {
            return []
        }

        let clientName = selectedClient.name.normalizedForLiDARClient
        return scans.filter { $0.clientName.normalizedForLiDARClient == clientName }
    }

    private func selectDefaultClientIfNeeded() {
        if selectedClientName.trimmed.isEmpty {
            selectedClientName = clients.first?.name ?? ""
        }
    }

    private func startScan(for client: Client) {
        let scan = LiDARScan(
            title: "\(client.name) - Whole Home Scan",
            clientName: client.name,
            clientAddress: client.installAddress,
            roomName: "Whole Home",
            notes: notes.trimmed.isEmpty ? client.installNotes : notes.trimmed
        )

        selectedClientName = client.name
        modelContext.insert(scan)
        try? modelContext.save()
        activeScanLaunch = LiDARScanLaunch(scan: scan, startsScanning: true)
    }
}

private struct LiDARSetupView: View {
    let client: Client
    @Binding var notes: String
    let draftScans: [LiDARScan]
    let startScan: () -> Void
    let openDraftScan: (LiDARScan) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(client.name)
                        .font(.largeTitle.bold())
                        .foregroundStyle(Color.imnextPrimaryText)

                    Text(locationSummary)
                        .font(.subheadline)
                        .foregroundStyle(Color.imnextSecondaryText)
                }

                VStack(alignment: .leading, spacing: 14) {
                    ScanStatusBadge()

                    Text("Create one continuous LiDAR scan before using this home as the AR command center.")
                        .font(.subheadline)
                        .foregroundStyle(Color.imnextSecondaryText)

                    TextField("Scan notes", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                        .textFieldStyle(.roundedBorder)

                    Button(action: startScan) {
                        Label("Start Whole-Home Scan", systemImage: "camera.viewfinder")
                    }
                    .imnextPrimaryActionButton()
                }
                .padding(18)
                .background(Color.imnextCardBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(Color.imnextBorder.opacity(0.72), lineWidth: 1)
                }

                if !draftScans.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Draft Whole-Home Scans")
                            .font(.headline)
                            .foregroundStyle(Color.imnextPrimaryText)

                        ForEach(draftScans) { scan in
                            Button {
                                openDraftScan(scan)
                            } label: {
                                LiDARScanRow(scan: scan)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(20)
        }
        .imnextAppBackground()
    }

    private var locationSummary: String {
        let summary = [client.buildingName, client.floor, client.installAddress]
            .map(\.trimmed)
            .filter { !$0.isEmpty }
            .joined(separator: " • ")

        return summary.isEmpty ? "No location saved" : summary
    }
}

private struct ScanStatusBadge: View {
    var body: some View {
        Text("No saved floor plan")
            .font(.caption.weight(.bold))
            .foregroundStyle(Color.brandOrange)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Color.imnextAccentBackground, in: Capsule())
    }
}

private struct LiDARScanLaunch: Identifiable {
    let scan: LiDARScan
    var startsScanning = false

    var id: UUID {
        scan.id
    }
}

struct LiDARScanWorkspaceView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Client.name) private var clients: [Client]
    @Query(sort: \TaskItem.createdAt, order: .reverse) private var tasks: [TaskItem]
    @Bindable var scan: LiDARScan

    let startsScanning: Bool
    let showsCloseButton: Bool

    @State private var workspaceMode: WorkspaceMode
    @State private var isScanning = false
    @State private var captureStatus = "Ready to scan the whole home."
    @State private var selectedProduct = LiDARProductCatalogItem.catalog[0]
    @State private var placementTarget: LiDARPlacementTarget = .wall
    @State private var showsNetworkLinks = true
    @State private var placementRequestID = 0
    @State private var saveRequestID = 0
    @State private var layoutStatus = "No product layout saved yet."
    @State private var newRoomSectionName = ""
    @State private var exportPackage: RoomPlanExportPackage?
    @State private var didApplyInitialScanState = false
    @State private var selectedCommandPanel: ARCommandPanel?

    init(scan: LiDARScan, startsScanning: Bool = false, showsCloseButton: Bool = true) {
        self.scan = scan
        self.startsScanning = startsScanning
        self.showsCloseButton = showsCloseButton
        _workspaceMode = State(initialValue: startsScanning || !scan.isSavedFloorPlan ? .scan : .floorPlan)
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                workspaceSurface

                if workspaceMode == .products, LiDARDeviceSupport.isARPlacementSupported {
                    PlacementReticleView(target: placementTarget)
                }

                VStack(spacing: 0) {
                    workspaceHeader

                    Spacer(minLength: 16)

                    bottomControls
                }
                .padding(.horizontal, 14)
                .padding(.top, proxy.safeAreaInsets.top + 8)
                .padding(.bottom, max(proxy.safeAreaInsets.bottom, 10))
            }
            .ignoresSafeArea()
        }
        .background(Color.black)
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .sheet(item: $exportPackage) { package in
            ActivityShareSheet(activityItems: package.fileURLs)
        }
        .task {
            startScanningIfRequested()
        }
    }

    private var workspaceHeader: some View {
        VStack(spacing: 10) {
            HStack(alignment: .center, spacing: 12) {
                if showsCloseButton {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.headline.weight(.semibold))
                            .frame(width: 38, height: 38)
                    }
                    .buttonStyle(.bordered)
                    .clipShape(Circle())
                    .accessibilityLabel("Close floor plan")
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(scan.roomName)
                        .font(.headline)
                        .lineLimit(1)

                    Text(scan.clientName)
                        .font(.caption)
                        .foregroundStyle(Color.imnextSecondaryText)
                        .lineLimit(1)
                }

                Spacer()

                Label(workspaceStatusTitle, systemImage: workspaceStatusSystemImage)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(workspaceStatusColor)
            }

            HStack(spacing: 10) {
                Picker("Mode", selection: $workspaceMode) {
                    ForEach(WorkspaceMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 290)

                Text("\(scan.wallCount) walls • \(scan.roomSections.count) rooms • \(scan.placedProductCount) items")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.imnextSecondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
        }
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
    }

    @ViewBuilder
    private var workspaceSurface: some View {
        switch workspaceMode {
        case .scan:
            scanSurface
        case .floorPlan:
            floorPlanSurface
        case .products:
            productPlacementSurface
        }
    }

    @ViewBuilder
    private var scanSurface: some View {
        if LiDARDeviceSupport.isRoomCaptureSupported {
            RoomCaptureContainer(
                isScanning: $isScanning,
                onRoomUpdated: { room in
                    updateScanCounts(with: room, markCaptured: false)
                },
                onCaptureFinished: { room in
                    isScanning = false
                    updateScanCounts(with: room, markCaptured: true)
                    captureStatus = "Whole-home scan captured. Open Rooms to separate areas."
                },
                onError: { message in
                    isScanning = false
                    captureStatus = message
                }
            )
            .ignoresSafeArea()
        } else {
            UnsupportedDevicePanel(
                systemImage: "camera.metering.unknown",
                title: "LiDAR Scan Requires a Supported Device",
                message: "Run this on a LiDAR-capable iPhone Pro or iPad Pro. The simulator can build the feature but cannot perform the whole-home scan."
            )
        }
    }

    @ViewBuilder
    private var productPlacementSurface: some View {
        if LiDARDeviceSupport.isARPlacementSupported {
            ProductPlacementARView(
                placements: sortedPlacements,
                selectedProduct: selectedProduct,
                placementTarget: placementTarget,
                showsNetworkLinks: showsNetworkLinks,
                placementRequestID: placementRequestID,
                saveRequestID: saveRequestID,
                onProductPlaced: addPlacement,
                onLayoutSaved: savePlacementTransforms
            )
            .ignoresSafeArea()
        } else {
            UnsupportedDevicePanel(
                systemImage: "arkit",
                title: "AR Placement Requires a Real Device",
                message: "Open IMNEXT on an iPhone or iPad to place products in the scanned room."
            )
        }
    }

    private var floorPlanSurface: some View {
        ZStack {
            Color.black

            LiDARFloorPlanMapView(scan: scan, showsNetworkLinks: showsNetworkLinks)
                .padding(.horizontal, 14)
                .padding(.top, 110)
                .padding(.bottom, 150)
        }
        .ignoresSafeArea()
    }

    @ViewBuilder
    private var bottomControls: some View {
        VStack(spacing: 10) {
            if workspaceMode == .scan {
                scanControls
            } else {
                networkLinkControls
            }

            if let selectedCommandPanel {
                commandPanelSheet(for: selectedCommandPanel)
            }

            commandMenuBar
        }
    }

    private var commandMenuBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(ARCommandPanel.allCases) { panel in
                    Button {
                        toggleCommandPanel(panel)
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: panel.systemImage)
                                .font(.headline.weight(.semibold))

                            Text(panel.title)
                                .font(.caption2.weight(.semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.74)
                        }
                        .frame(width: 72, height: 52)
                        .foregroundStyle(selectedCommandPanel == panel ? Color.imnextOnAccent : Color.imnextPrimaryText)
                        .background(
                            selectedCommandPanel == panel ? Color.brandOrange : Color.imnextCardBackground.opacity(0.74),
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(8)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func commandPanelSheet(for panel: ARCommandPanel) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(panel.title, systemImage: panel.systemImage)
                    .font(.headline)
                    .foregroundStyle(Color.imnextPrimaryText)

                Spacer()

                Button {
                    selectedCommandPanel = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color.imnextSecondaryText)
                .accessibilityLabel("Close \(panel.title)")
            }

            ScrollView {
                commandPanelContent(for: panel)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxHeight: panel.maxHeight)
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    @ViewBuilder
    private func commandPanelContent(for panel: ARCommandPanel) -> some View {
        switch panel {
        case .devices:
            devicesPanel
        case .rooms:
            roomsPanel
        case .tasks:
            tasksPanel
        case .codes:
            codesPanel
        case .notes:
            notesPanel
        case .addItem:
            productControls
        }
    }

    private var roomsPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !scan.hasCapturedRoom {
                EmptyCommandPanel(
                    systemImage: "rectangle.3.group",
                    title: "Finish the scan first",
                    message: "Room sections can be added after the long scan is captured."
                )
            } else {
                if scan.roomSections.isEmpty {
                    EmptyCommandPanel(
                        systemImage: "rectangle.3.group",
                        title: "No room sections yet",
                        message: "Add room names to separate this whole-home scan."
                    )
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(Array(scan.roomSections.enumerated()), id: \.offset) { index, _ in
                            HStack(spacing: 8) {
                                TextField("Room name", text: roomSectionBinding(at: index))
                                    .textFieldStyle(.roundedBorder)
                                    .textInputAutocapitalization(.words)

                                Button(role: .destructive) {
                                    deleteRoomSection(at: index)
                                } label: {
                                    Image(systemName: "minus.circle.fill")
                                        .font(.title3)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Delete room section")
                            }
                        }
                    }
                }

                HStack(spacing: 8) {
                    TextField("New room name", text: $newRoomSectionName)
                        .textFieldStyle(.roundedBorder)
                        .textInputAutocapitalization(.words)

                    Button {
                        addRoomSection()
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.brandOrange)
                    .disabled(newRoomSectionName.trimmed.isEmpty)
                    .accessibilityLabel("Add room section")
                }
            }
        }
    }

    @ViewBuilder
    private var devicesPanel: some View {
        if sortedClientDevices.isEmpty {
            EmptyCommandPanel(
                systemImage: "switch.2",
                title: "No devices yet",
                message: "Add devices from the client profile or use Add Item to place planned products."
            )
        } else {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(sortedClientDevices) { device in
                    CommandInfoRow(
                        title: device.name,
                        detail: device.deviceType.trimmed.isEmpty ? device.notes : device.deviceType,
                        badge: device.homeKitSetupCode.trimmed.isEmpty ? nil : "Code saved"
                    )
                }
            }
        }
    }

    @ViewBuilder
    private var tasksPanel: some View {
        if openTasks.isEmpty {
            EmptyCommandPanel(
                systemImage: "checklist",
                title: "No open tasks",
                message: "Service tasks will appear here while reviewing the home."
            )
        } else {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(openTasks.prefix(6))) { task in
                    CommandInfoRow(
                        title: task.title,
                        detail: task.notes,
                        badge: nil
                    )
                }
            }
        }
    }

    @ViewBuilder
    private var codesPanel: some View {
        if devicesWithSetupCodes.isEmpty {
            EmptyCommandPanel(
                systemImage: "qrcode.viewfinder",
                title: "No setup codes saved",
                message: "Setup codes saved on client devices will appear here."
            )
        } else {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(devicesWithSetupCodes) { device in
                    CommandInfoRow(
                        title: device.name,
                        detail: device.homeKitSetupCode,
                        badge: device.deviceType.trimmed.isEmpty ? nil : device.deviceType
                    )
                }
            }
        }
    }

    @ViewBuilder
    private var notesPanel: some View {
        if scan.notes.trimmed.isEmpty &&
            (matchingClient?.installNotes.trimmed.isEmpty ?? true) &&
            (matchingClient?.notes.trimmed.isEmpty ?? true) {
            EmptyCommandPanel(
                systemImage: "note.text",
                title: "No notes saved",
                message: "Client and scan notes will stay available here during AR review."
            )
        } else {
            VStack(alignment: .leading, spacing: 12) {
                if !scan.notes.trimmed.isEmpty {
                    CommandNoteBlock(title: "Scan Notes", note: scan.notes)
                }

                if let matchingClient, !matchingClient.installNotes.trimmed.isEmpty {
                    CommandNoteBlock(title: "Install Notes", note: matchingClient.installNotes)
                }

                if let matchingClient, !matchingClient.notes.trimmed.isEmpty {
                    CommandNoteBlock(title: "Client Notes", note: matchingClient.notes)
                }
            }
        }
    }

    private func toggleCommandPanel(_ panel: ARCommandPanel) {
        if selectedCommandPanel == panel {
            selectedCommandPanel = nil
            return
        }

        selectedCommandPanel = panel

        if panel == .addItem {
            workspaceMode = .products
        }
    }

    private var scanControls: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(captureStatus)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.imnextPrimaryText)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 10) {
                Button {
                    isScanning.toggle()
                    captureStatus = isScanning ? "Scanning. Walk slowly through the home." : "Processing whole-home capture."
                } label: {
                    Label(isScanning ? "Finish Scan" : "Start Long Scan", systemImage: isScanning ? "stop.circle.fill" : "record.circle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(isScanning ? .red : Color.brandOrange)

                Button {
                    exportCapturedRoom()
                } label: {
                    Label("Share", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(Color.brandOrange)
                .disabled(!scan.canExportRoomModel || isScanning)
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
    }

    private var networkLinkControls: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Toggle(isOn: $showsNetworkLinks) {
                    Label("Router Links", systemImage: "point.3.connected.trianglepath.dotted")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.imnextPrimaryText)
                }
                .tint(Color.brandOrange)

                Spacer(minLength: 12)

                FloorPlanMetricPill(title: "router", value: routerPlacement == nil ? "0" : "1")
                FloorPlanMetricPill(title: "linked", value: "\(networkLinkedPlacements.count)")
            }

            Text(networkLinkStatusText)
                .font(.caption)
                .foregroundStyle(Color.imnextSecondaryText)
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
    }

    private var productControls: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Label(selectedProduct.name, systemImage: selectedProduct.systemImage)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)

                Spacer()

                Label(placementTarget.title, systemImage: placementTarget.systemImage)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.imnextSecondaryText)
            }

            Picker("Placement target", selection: $placementTarget) {
                ForEach(LiDARPlacementTarget.allCases) { target in
                    Text(target.title).tag(target)
                }
            }
            .pickerStyle(.segmented)

            if !clientDeviceProducts.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Client Devices")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.imnextSecondaryText)

                    productChipScroll(products: clientDeviceProducts)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Product Catalog")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.imnextSecondaryText)

                productChipScroll(products: LiDARProductCatalogItem.catalog)
            }

            HStack(spacing: 10) {
                Button {
                    placementRequestID += 1
                    layoutStatus = "Placed \(selectedProduct.name) at the \(placementTarget.title.lowercased()) target."
                } label: {
                    Label("Place at Reticle", systemImage: "plus.viewfinder")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.brandOrange)

                Button {
                    saveRequestID += 1
                } label: {
                    Label("Save Layout", systemImage: "square.and.arrow.down")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(Color.brandOrange)
            }

            Text(layoutStatus)
                .font(.caption)
                .foregroundStyle(Color.imnextSecondaryText)

            if !sortedPlacements.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(sortedPlacements) { placement in
                            PlacedProductChip(placement: placement) {
                                deletePlacement(placement)
                            }
                        }
                    }
                }
            }
        }
    }

    private var openTasks: [TaskItem] {
        tasks.filter { !$0.isComplete }
    }

    private var sortedClientDevices: [SmartHomeDevice] {
        matchingClient?.devices.sorted { $0.createdAt < $1.createdAt } ?? []
    }

    private var devicesWithSetupCodes: [SmartHomeDevice] {
        sortedClientDevices.filter { !$0.homeKitSetupCode.trimmed.isEmpty }
    }

    private func productChipScroll(products: [LiDARProductCatalogItem]) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(products) { product in
                    ProductCatalogChip(
                        product: product,
                        isSelected: product == selectedProduct
                    ) {
                        selectedProduct = product
                    }
                }
            }
        }
    }

    private var sortedPlacements: [LiDARProductPlacement] {
        scan.productPlacements.sorted { $0.createdAt < $1.createdAt }
    }

    private var clientDeviceProducts: [LiDARProductCatalogItem] {
        matchingClient?.devices
            .sorted { $0.createdAt < $1.createdAt }
            .map(LiDARProductCatalogItem.item(for:)) ?? []
    }

    private var routerPlacement: LiDARProductPlacement? {
        sortedPlacements.first { $0.isRouterPlacement }
    }

    private var networkLinkedPlacements: [LiDARProductPlacement] {
        sortedPlacements.filter { $0.isNetworkLinkedDevicePlacement }
    }

    private var matchingClient: Client? {
        let normalizedScanClientName = scan.clientName.normalizedForLiDARClient

        return clients.first {
            $0.name.normalizedForLiDARClient == normalizedScanClientName
        }
    }

    private func startScanningIfRequested() {
        guard startsScanning, !didApplyInitialScanState else {
            return
        }

        didApplyInitialScanState = true

        guard LiDARDeviceSupport.isRoomCaptureSupported else {
            return
        }

        isScanning = true
        captureStatus = "Scanning. Walk slowly through the home."
    }

    private func updateScanCounts(with room: CapturedRoom, markCaptured: Bool) {
        scan.wallCount = room.walls.count
        scan.doorCount = room.doors.count
        scan.windowCount = room.windows.count
        scan.openingCount = room.openings.count
        scan.floorCount = room.floors.count
        scan.detectedObjectCount = room.objects.count

        if markCaptured {
            do {
                scan.capturedRoomData = try JSONEncoder().encode(room)
            } catch {
                captureStatus = "Scan captured, but IMNEXT could not save the export data."
            }

            scan.capturedAt = .now
            scan.updatedAt = .now
            try? modelContext.save()
        }
    }

    private func roomSectionBinding(at index: Int) -> Binding<String> {
        Binding {
            let sections = scan.roomSections
            guard sections.indices.contains(index) else {
                return ""
            }

            return sections[index]
        } set: { newValue in
            updateRoomSection(at: index, with: newValue)
        }
    }

    private func addRoomSection() {
        let cleanName = newRoomSectionName.trimmed

        guard !cleanName.isEmpty else {
            return
        }

        var sections = scan.roomSections
        sections.append(cleanName)
        scan.roomSections = sections
        scan.updatedAt = .now
        try? modelContext.save()
        newRoomSectionName = ""
    }

    private func updateRoomSection(at index: Int, with name: String) {
        var sections = scan.roomSections

        guard sections.indices.contains(index) else {
            return
        }

        sections[index] = name
        scan.roomSections = sections
        scan.updatedAt = .now
        try? modelContext.save()
    }

    private func deleteRoomSection(at index: Int) {
        var sections = scan.roomSections

        guard sections.indices.contains(index) else {
            return
        }

        sections.remove(at: index)
        scan.roomSections = sections
        scan.updatedAt = .now
        try? modelContext.save()
    }

    private func exportCapturedRoom() {
        guard let capturedRoomData = scan.capturedRoomData else {
            captureStatus = "Finish the whole-home scan before sharing the 3D model."
            return
        }

        do {
            exportPackage = try RoomPlanExportService.exportPackage(
                from: capturedRoomData,
                scanTitle: scan.title
            )
            captureStatus = "3D model export is ready to share."
        } catch {
            captureStatus = "Could not export the 3D model: \(error.localizedDescription)"
        }
    }

    private func addPlacement(product: LiDARProductCatalogItem, transform: LiDARProductTransform) -> LiDARProductPlacement {
        let placement = LiDARProductPlacement(
            productName: product.name,
            productCategory: product.category,
            productColorHex: product.colorHex,
            width: Double(product.dimensions.x),
            height: Double(product.dimensions.y),
            depth: Double(product.dimensions.z),
            positionX: Double(transform.position.x),
            positionY: Double(transform.position.y),
            positionZ: Double(transform.position.z),
            orientationX: Double(transform.orientation.imag.x),
            orientationY: Double(transform.orientation.imag.y),
            orientationZ: Double(transform.orientation.imag.z),
            orientationW: Double(transform.orientation.real),
            scaleX: Double(transform.scale.x),
            scaleY: Double(transform.scale.y),
            scaleZ: Double(transform.scale.z)
        )
        placement.scan = scan
        scan.productPlacements.append(placement)
        scan.updatedAt = .now
        modelContext.insert(placement)
        try? modelContext.save()
        return placement
    }

    private func savePlacementTransforms(_ updates: [LiDARPlacementTransformUpdate]) {
        for update in updates {
            guard let placement = scan.productPlacements.first(where: { $0.id == update.placementID }) else {
                continue
            }

            placement.positionX = Double(update.transform.position.x)
            placement.positionY = Double(update.transform.position.y)
            placement.positionZ = Double(update.transform.position.z)
            placement.orientationX = Double(update.transform.orientation.imag.x)
            placement.orientationY = Double(update.transform.orientation.imag.y)
            placement.orientationZ = Double(update.transform.orientation.imag.z)
            placement.orientationW = Double(update.transform.orientation.real)
            placement.scaleX = Double(update.transform.scale.x)
            placement.scaleY = Double(update.transform.scale.y)
            placement.scaleZ = Double(update.transform.scale.z)
            placement.updatedAt = .now
        }

        scan.updatedAt = .now
        try? modelContext.save()
        layoutStatus = "Saved \(updates.count) product placement\(updates.count == 1 ? "" : "s")."
    }

    private func deletePlacement(_ placement: LiDARProductPlacement) {
        modelContext.delete(placement)
        scan.updatedAt = .now
        try? modelContext.save()
        layoutStatus = "Removed \(placement.productName)."
    }

    private var workspaceStatusTitle: String {
        if scan.hasCapturedRoom && scan.capturedRoomData == nil {
            return "Sample"
        }

        return scan.hasCapturedRoom ? "Captured" : "Draft"
    }

    private var workspaceStatusSystemImage: String {
        if scan.hasCapturedRoom && scan.capturedRoomData == nil {
            return "square.dashed.inset.filled"
        }

        return scan.hasCapturedRoom ? "checkmark.seal.fill" : "clock"
    }

    private var workspaceStatusColor: Color {
        if scan.hasCapturedRoom && scan.capturedRoomData == nil {
            return Color.imnextHomeBlue
        }

        return scan.hasCapturedRoom ? .green : Color.brandOrange
    }

    private var networkLinkStatusText: String {
        if routerPlacement == nil {
            return "Place a Wi-Fi router to show the glowing path back to smart home devices."
        }

        if networkLinkedPlacements.isEmpty {
            return "The router is placed, but there are no smart home devices linked yet."
        }

        if showsNetworkLinks {
            return "Showing \(networkLinkedPlacements.count) glowing router path\(networkLinkedPlacements.count == 1 ? "" : "s") in the floor plan and AR view."
        }

        return "Router paths are hidden. Turn Router Links back on to restore the glowing network lines."
    }
}

private enum ARCommandPanel: String, CaseIterable, Identifiable {
    case devices
    case rooms
    case tasks
    case codes
    case notes
    case addItem

    var id: String { rawValue }

    var title: String {
        switch self {
        case .devices:
            "Devices"
        case .rooms:
            "Rooms"
        case .tasks:
            "Tasks"
        case .codes:
            "Codes"
        case .notes:
            "Notes"
        case .addItem:
            "Add Item"
        }
    }

    var systemImage: String {
        switch self {
        case .devices:
            "switch.2"
        case .rooms:
            "rectangle.3.group.fill"
        case .tasks:
            "checklist"
        case .codes:
            "qrcode.viewfinder"
        case .notes:
            "note.text"
        case .addItem:
            "plus.viewfinder"
        }
    }

    var maxHeight: CGFloat {
        switch self {
        case .addItem:
            330
        case .rooms:
            300
        default:
            220
        }
    }
}

private enum WorkspaceMode: String, CaseIterable, Identifiable {
    case scan
    case floorPlan
    case products

    var id: String { rawValue }

    var title: String {
        switch self {
        case .scan:
            "Scan"
        case .floorPlan:
            "Floor Plan"
        case .products:
            "AR View"
        }
    }

    var systemImage: String {
        switch self {
        case .scan:
            "viewfinder"
        case .floorPlan:
            "square.grid.3x3.middle.filled"
        case .products:
            "arkit"
        }
    }
}

private struct CommandInfoRow: View {
    let title: String
    let detail: String
    let badge: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.imnextPrimaryText)
                    .lineLimit(2)

                Spacer(minLength: 8)

                if let badge, !badge.trimmed.isEmpty {
                    Text(badge)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(Color.brandOrange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.imnextAccentBackground, in: Capsule())
                }
            }

            if !detail.trimmed.isEmpty {
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(Color.imnextSecondaryText)
                    .lineLimit(3)
            }
        }
        .padding(10)
        .background(Color.imnextCardBackground.opacity(0.74), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

private struct CommandNoteBlock: View {
    let title: String
    let note: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(Color.brandOrange)

            Text(note)
                .font(.subheadline)
                .foregroundStyle(Color.imnextPrimaryText)
                .lineLimit(5)
        }
        .padding(10)
        .background(Color.imnextCardBackground.opacity(0.74), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

private struct EmptyCommandPanel: View {
    let systemImage: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: systemImage)
                .font(.title2.weight(.semibold))
                .foregroundStyle(Color.brandOrange)

            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.imnextPrimaryText)

            Text(message)
                .font(.caption)
                .foregroundStyle(Color.imnextSecondaryText)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }
}

private struct LiDARScanRow: View {
    let scan: LiDARScan

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(scan.title)
                        .font(.headline)
                        .foregroundStyle(Color.imnextPrimaryText)

                    Text(scan.roomSectionSummary)
                        .font(.subheadline)
                        .foregroundStyle(Color.brandOrange)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.imnextSecondaryText)
            }

            HStack(spacing: 12) {
                Label("\(scan.wallCount) walls", systemImage: "square.split.bottomrightquarter")
                Label("\(scan.roomSections.count) rooms", systemImage: "rectangle.3.group.fill")
                Label("\(scan.placedProductCount) products", systemImage: "shippingbox.fill")
            }
            .font(.caption)
            .foregroundStyle(Color.imnextSecondaryText)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.imnextCardBackground, in: RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.imnextBorder.opacity(0.55), lineWidth: 1)
        }
    }
}

private struct CaptureMetricCard: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.headline.bold())
                .foregroundStyle(Color.brandOrange)

            Text(title)
                .font(.caption)
                .foregroundStyle(Color.imnextSecondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color.imnextAccentBackground, in: RoundedRectangle(cornerRadius: 10))
    }
}

private struct FloorPlanMetricPill: View {
    let title: String
    let value: String

    var body: some View {
        HStack(spacing: 4) {
            Text(value)
                .font(.caption.weight(.bold))

            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Color.imnextSecondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 7)
        .background(Color.imnextAccentBackground.opacity(0.82), in: Capsule())
    }
}

private struct PlacementReticleView: View {
    let target: LiDARPlacementTarget

    var body: some View {
        ZStack {
            Circle()
                .stroke(.white.opacity(0.9), lineWidth: 2)
                .frame(width: 58, height: 58)

            Circle()
                .fill(.white.opacity(0.18))
                .frame(width: 42, height: 42)

            Image(systemName: target.systemImage)
                .font(.headline.weight(.bold))
                .foregroundStyle(.white)

            VStack {
                Rectangle()
                    .fill(.white.opacity(0.9))
                    .frame(width: 2, height: 12)

                Spacer()

                Rectangle()
                    .fill(.white.opacity(0.9))
                    .frame(width: 2, height: 12)
            }
            .frame(height: 78)

            HStack {
                Rectangle()
                    .fill(.white.opacity(0.9))
                    .frame(width: 12, height: 2)

                Spacer()

                Rectangle()
                    .fill(.white.opacity(0.9))
                    .frame(width: 12, height: 2)
            }
            .frame(width: 78)
        }
        .shadow(color: .black.opacity(0.45), radius: 8, x: 0, y: 3)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct ProductCatalogChip: View {
    let product: LiDARProductCatalogItem
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: product.systemImage)
                    .font(.title3)

                Text(product.name)
                    .font(.caption.weight(.semibold))
                    .lineLimit(2)

                Text(product.dimensionText)
                    .font(.caption2)
                    .foregroundStyle(Color.imnextSecondaryText)
            }
            .frame(width: 126, height: 104, alignment: .leading)
            .padding(10)
            .foregroundStyle(isSelected ? product.selectedForegroundColor : Color(productHex: product.colorHex))
            .background(isSelected ? Color(productHex: product.colorHex) : Color.imnextCardBackground, in: RoundedRectangle(cornerRadius: 12))
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color(productHex: product.colorHex).opacity(0.28), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }
}

private struct PlacedProductChip: View {
    let placement: LiDARProductPlacement
    let deleteAction: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(Color(productHex: placement.productColorHex))
                .frame(width: 10, height: 10)

            VStack(alignment: .leading, spacing: 2) {
                Text(placement.productName)
                    .font(.caption.weight(.semibold))

                Text(placement.productCategory)
                    .font(.caption2)
                    .foregroundStyle(Color.imnextSecondaryText)
            }

            Button(role: .destructive, action: deleteAction) {
                Image(systemName: "xmark.circle.fill")
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.imnextCardBackground, in: RoundedRectangle(cornerRadius: 12))
    }
}

private struct UnsupportedDevicePanel: View {
    let systemImage: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: systemImage)
                .font(.system(size: 48, weight: .semibold))
                .foregroundStyle(Color.brandOrange)

            Text(title)
                .font(.title2.bold())
                .multilineTextAlignment(.center)

            Text(message)
                .font(.body)
                .foregroundStyle(Color.imnextSecondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            IMNEXTAppBackground()
        }
    }
}

private struct RoomPlanExportPackage: Identifiable {
    let id = UUID()
    let fileURLs: [URL]
}

private enum RoomPlanExportService {
    static func exportPackage(from capturedRoomData: Data, scanTitle: String) throws -> RoomPlanExportPackage {
        let capturedRoom = try JSONDecoder().decode(CapturedRoom.self, from: capturedRoomData)
        let folderURL = FileManager.default.temporaryDirectory
            .appending(path: "IMNEXT-RoomPlan-Exports")
            .appending(path: "\(safeFileName(scanTitle))-\(UUID().uuidString)")
        let usdzURL = folderURL.appending(path: "Room.usdz")
        let jsonURL = folderURL.appending(path: "Room.json")

        try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
        try capturedRoomData.write(to: jsonURL, options: .atomic)
        try capturedRoom.export(to: usdzURL, exportOptions: .mesh)

        return RoomPlanExportPackage(fileURLs: [usdzURL, jsonURL])
    }

    private static func safeFileName(_ title: String) -> String {
        let allowedCharacters = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
        let fragments = title.unicodeScalars.map { scalar -> Character in
            allowedCharacters.contains(scalar) ? Character(scalar) : "-"
        }
        let cleanedTitle = String(fragments)
            .split(separator: "-")
            .joined(separator: "-")

        return cleanedTitle.isEmpty ? "Room-Scan" : cleanedTitle
    }
}

private struct ActivityShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

private extension LiDARScan {
    var isSavedFloorPlan: Bool {
        hasCapturedRoom || capturedRoomData != nil
    }
}

private extension String {
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var normalizedForLiDARClient: String {
        trimmed.lowercased()
    }
}

#Preview {
    LiDARScansView()
        .modelContainer(for: [Client.self, SmartHomeDevice.self, TaskItem.self, LiDARScan.self, LiDARProductPlacement.self], inMemory: true)
}
