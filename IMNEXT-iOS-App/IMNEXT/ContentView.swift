import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(IMNEXTScreenMode.storageKey) private var screenModeRawValue = IMNEXTScreenMode.daytime.rawValue
    @AppStorage("imnextLastSelectedClientName") private var selectedClientName = ""
    @State private var selectedTab: IMNEXTMainTab = .home

    private var screenMode: IMNEXTScreenMode {
        IMNEXTScreenMode(rawValue: screenModeRawValue) ?? .daytime
    }

    var body: some View {
        mainTabs
            .imnextScreenMode(screenMode)
    }

    private var mainTabs: some View {
        TabView(selection: $selectedTab) {
            DashboardView(
                selectedClientName: $selectedClientName,
                onOpenClient: openClientInFloorPlan
            )
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }
                .tag(IMNEXTMainTab.home)

            LiDARScansView(selectedClientName: $selectedClientName)
                .tabItem {
                    Label("AR / Floor Plan", systemImage: "arkit")
                }
                .tag(IMNEXTMainTab.floorPlan)

            MoreView(
                selectedClientName: $selectedClientName,
                openSelectedClientInFloorPlan: {
                    selectedTab = .floorPlan
                }
            )
                .tabItem {
                    Label("More", systemImage: "ellipsis.circle.fill")
                }
                .tag(IMNEXTMainTab.more)
        }
        .tint(Color.brandOrange)
        .toolbarBackground(Color.imnextCardBackground, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .task {
            seedDefaultStaff()
            seedJonathanDemoClient()
            seedPacificGateClients()
            seedMockTasks()
            seedMockGoals()
            restoreSelectedClientAndPreferredTab()
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                restoreSelectedClientAndPreferredTab()
            }
        }
    }

    private func openClientInFloorPlan(_ client: Client) {
        selectedClientName = client.name
        selectedTab = .floorPlan
    }

    private func seedDefaultStaff() {
        let descriptor = FetchDescriptor<StaffMember>()
        let staffMembers = (try? modelContext.fetch(descriptor)) ?? []
        let existingNames = Set(staffMembers.map { normalizedName($0.name) })

        for staffMember in StaffMember.defaultStaff where !existingNames.contains(normalizedName(staffMember.name)) {
            modelContext.insert(staffMember)
        }

        try? modelContext.save()
    }

    private func seedJonathanDemoClient() {
        let client = Client.jonathanOsunaDemoClient
        let descriptor = FetchDescriptor<Client>()
        let clients = (try? modelContext.fetch(descriptor)) ?? []
        let seededClient: Client

        if let existingClient = clients.first(where: { normalizedName($0.name) == normalizedName(client.name) }) {
            updateDemoClient(existingClient, with: client)
            seededClient = existingClient
        } else {
            modelContext.insert(client)
            seededClient = client
        }

        seedDemoDevices(for: seededClient)
        seedDemoFloorPlan(for: seededClient)
        try? modelContext.save()
    }

    private func seedPacificGateClients() {
        let descriptor = FetchDescriptor<Client>()
        let clients = (try? modelContext.fetch(descriptor)) ?? []
        var clientsByName: [String: Client] = [:]

        for client in clients {
            clientsByName[normalizedName(client.name)] = client
        }

        for (index, client) in Client.pacificGateClients.enumerated() {
            if let existingClient = clientsByName[normalizedName(client.name)] {
                updatePacificGateClient(existingClient, with: client)
            } else if let legacyClient = legacyPacificGateClient(at: index, clientsByName: clientsByName) {
                legacyClient.name = client.name
                updatePacificGateClient(legacyClient, with: client)
            } else {
                modelContext.insert(client)
            }
        }

        try? modelContext.save()
    }

    private func legacyPacificGateClient(at index: Int, clientsByName: [String: Client]) -> Client? {
        guard Client.legacyPacificGateClientNames.indices.contains(index) else {
            return nil
        }

        return clientsByName[normalizedName(Client.legacyPacificGateClientNames[index])]
    }

    private func updateDemoClient(_ existingClient: Client, with client: Client) {
        existingClient.notes = client.notes
        existingClient.installAddress = client.installAddress
        existingClient.buildingName = client.buildingName

        if isBlank(existingClient.wifiNetworkName) {
            existingClient.wifiNetworkName = client.wifiNetworkName
        }

        if isBlank(existingClient.routerModel) {
            existingClient.routerModel = client.routerModel
        }

        if isBlank(existingClient.installNotes) {
            existingClient.installNotes = client.installNotes
        }

        updateServiceWorkflowFields(existingClient, with: client)
    }

    private func seedDemoDevices(for client: Client) {
        let demoDevices = [
            SmartHomeDevice(name: "Front Door Camera", deviceType: "Camera", homeKitSetupCode: "111-22-333", notes: "Example entry camera for client demos.", client: client),
            SmartHomeDevice(name: "Living Room Hub", deviceType: "Hub", homeKitSetupCode: "222-33-444", notes: "Example central smart home hub.", client: client),
            SmartHomeDevice(name: "Living Room Wi-Fi Router", deviceType: "Network", homeKitSetupCode: "888-11-999", notes: "Example primary router for AR network path demos.", client: client),
            SmartHomeDevice(name: "Front Door Lock", deviceType: "Lock", homeKitSetupCode: "333-44-555", notes: "Example smart lock for handoff walkthroughs.", client: client),
            SmartHomeDevice(name: "Hallway Motion Sensor", deviceType: "Sensor", homeKitSetupCode: "444-55-666", notes: "Example motion sensor for automations.", client: client),
            SmartHomeDevice(name: "Thermostat", deviceType: "Climate", homeKitSetupCode: "555-66-777", notes: "Example climate control accessory.", client: client)
        ]
        let descriptor = FetchDescriptor<SmartHomeDevice>()
        let allDevices = (try? modelContext.fetch(descriptor)) ?? []
        let existingDemoDevices = allDevices.filter { normalizedName($0.client?.name ?? "") == normalizedName(client.name) }
        var existingDevicesByName: [String: SmartHomeDevice] = [:]

        for device in existingDemoDevices.sorted(by: { $0.createdAt < $1.createdAt }) {
            let deviceKey = normalizedName(device.name)

            if let existingDevice = existingDevicesByName[deviceKey] {
                mergeDevice(existingDevice, with: device)
                modelContext.delete(device)
            } else {
                existingDevicesByName[deviceKey] = device
            }
        }

        for device in demoDevices {
            if let existingDevice = existingDevicesByName[normalizedName(device.name)] {
                updateDemoDevice(existingDevice, with: device)
            } else {
                modelContext.insert(device)
            }
        }
    }

    private func seedDemoFloorPlan(for client: Client) {
        let layout = LiDARFloorPlanLayout.demo
        let descriptor = FetchDescriptor<LiDARScan>(sortBy: [SortDescriptor(\.createdAt)])
        let allScans = (try? modelContext.fetch(descriptor)) ?? []
        let clientName = normalizedName(client.name)
        let clientScans = allScans.filter { normalizedName($0.clientName) == clientName }
        let demoTitle = demoFloorPlanTitle(for: client)
        let existingDemoScan = clientScans.first { normalizedName($0.title) == normalizedName(demoTitle) }
        let otherSavedScans = clientScans.filter {
            normalizedName($0.title) != normalizedName(demoTitle) &&
            ($0.hasCapturedRoom || $0.capturedRoomData != nil)
        }

        if let existingDemoScan {
            hydrateDemoFloorPlan(existingDemoScan, client: client, layout: layout, shouldStayOlderThanRealScans: !otherSavedScans.isEmpty)
            seedDemoPlacements(for: existingDemoScan, layout: layout)
            return
        }

        guard otherSavedScans.isEmpty else {
            return
        }

        let demoScan = LiDARScan(
            title: demoTitle,
            clientName: client.name,
            clientAddress: client.installAddress,
            roomName: "Whole Home",
            roomSectionsText: layout.roomSectionNames.joined(separator: "\n"),
            notes: client.installNotes,
            wallCount: layout.seededWallCount,
            doorCount: layout.seededDoorCount,
            windowCount: layout.seededWindowCount,
            openingCount: layout.seededOpeningCount,
            floorCount: layout.seededFloorCount,
            detectedObjectCount: layout.seededDetectedObjectCount,
            capturedAt: LiDARFloorPlanLayout.demoSeedDate,
            createdAt: LiDARFloorPlanLayout.demoSeedDate,
            updatedAt: LiDARFloorPlanLayout.demoSeedDate
        )

        modelContext.insert(demoScan)
        seedDemoPlacements(for: demoScan, layout: layout)
    }

    private func hydrateDemoFloorPlan(
        _ scan: LiDARScan,
        client: Client,
        layout: LiDARFloorPlanLayout,
        shouldStayOlderThanRealScans: Bool
    ) {
        if isBlank(scan.clientAddress) {
            scan.clientAddress = client.installAddress
        }

        if isBlank(scan.roomName) {
            scan.roomName = "Whole Home"
        }

        if scan.roomSections.isEmpty {
            scan.roomSections = layout.roomSectionNames
        }

        if isBlank(scan.notes) {
            scan.notes = client.installNotes
        }

        if scan.wallCount == 0 {
            scan.wallCount = layout.seededWallCount
        }

        if scan.doorCount == 0 {
            scan.doorCount = layout.seededDoorCount
        }

        if scan.windowCount == 0 {
            scan.windowCount = layout.seededWindowCount
        }

        if scan.openingCount == 0 {
            scan.openingCount = layout.seededOpeningCount
        }

        if scan.floorCount == 0 {
            scan.floorCount = layout.seededFloorCount
        }

        if scan.detectedObjectCount == 0 {
            scan.detectedObjectCount = layout.seededDetectedObjectCount
        }

        if !scan.hasCapturedRoom && scan.capturedRoomData == nil {
            scan.capturedAt = LiDARFloorPlanLayout.demoSeedDate
        }

        if shouldStayOlderThanRealScans {
            if scan.createdAt > LiDARFloorPlanLayout.demoSeedDate {
                scan.createdAt = LiDARFloorPlanLayout.demoSeedDate
            }

            if scan.updatedAt > LiDARFloorPlanLayout.demoSeedDate {
                scan.updatedAt = LiDARFloorPlanLayout.demoSeedDate
            }
        }
    }

    private func seedDemoPlacements(for scan: LiDARScan, layout: LiDARFloorPlanLayout) {
        var placementsByName: [String: LiDARProductPlacement] = [:]

        for placement in scan.productPlacements.sorted(by: { $0.createdAt < $1.createdAt }) {
            let placementKey = normalizedName(placement.productName)

            if let existingPlacement = placementsByName[placementKey] {
                mergeDemoPlacement(existingPlacement, with: placement)
                modelContext.delete(placement)
            } else {
                placementsByName[placementKey] = placement
            }
        }

        for samplePlacement in layout.samplePlacements(for: scan) {
            let placementKey = normalizedName(samplePlacement.productName)

            if let existingPlacement = placementsByName[placementKey] {
                updateDemoPlacement(existingPlacement, with: samplePlacement)
            } else {
                modelContext.insert(samplePlacement)
            }
        }
    }

    private func mergeDemoPlacement(_ existingPlacement: LiDARProductPlacement, with duplicatePlacement: LiDARProductPlacement) {
        if isBlank(existingPlacement.productCategory) {
            existingPlacement.productCategory = duplicatePlacement.productCategory
        }

        if isBlank(existingPlacement.productColorHex) {
            existingPlacement.productColorHex = duplicatePlacement.productColorHex
        }

        if existingPlacement.width == 0 {
            existingPlacement.width = duplicatePlacement.width
        }

        if existingPlacement.height == 0 {
            existingPlacement.height = duplicatePlacement.height
        }

        if existingPlacement.depth == 0 {
            existingPlacement.depth = duplicatePlacement.depth
        }

        if isBlank(existingPlacement.notes) {
            existingPlacement.notes = duplicatePlacement.notes
        }
    }

    private func updateDemoPlacement(_ existingPlacement: LiDARProductPlacement, with placement: LiDARProductPlacement) {
        if isBlank(existingPlacement.productCategory) {
            existingPlacement.productCategory = placement.productCategory
        }

        if isBlank(existingPlacement.productColorHex) {
            existingPlacement.productColorHex = placement.productColorHex
        }

        if existingPlacement.width == 0 {
            existingPlacement.width = placement.width
        }

        if existingPlacement.height == 0 {
            existingPlacement.height = placement.height
        }

        if existingPlacement.depth == 0 {
            existingPlacement.depth = placement.depth
        }

        if isBlank(existingPlacement.notes) {
            existingPlacement.notes = placement.notes
        }
    }

    private func mergeDevice(_ existingDevice: SmartHomeDevice, with duplicateDevice: SmartHomeDevice) {
        if isBlank(existingDevice.homeKitSetupCode) {
            existingDevice.homeKitSetupCode = duplicateDevice.homeKitSetupCode
        }

        if isBlank(existingDevice.deviceType) {
            existingDevice.deviceType = duplicateDevice.deviceType
        }

        if isBlank(existingDevice.notes) {
            existingDevice.notes = duplicateDevice.notes
        }
    }

    private func updateDemoDevice(_ existingDevice: SmartHomeDevice, with device: SmartHomeDevice) {
        if isBlank(existingDevice.homeKitSetupCode) {
            existingDevice.homeKitSetupCode = device.homeKitSetupCode
        }

        if isBlank(existingDevice.deviceType) {
            existingDevice.deviceType = device.deviceType
        }

        if isBlank(existingDevice.notes) {
            existingDevice.notes = device.notes
        }
    }

    private func seedMockTasks() {
        let descriptor = FetchDescriptor<TaskItem>()
        let tasks = (try? modelContext.fetch(descriptor)) ?? []
        var tasksByTitle: [String: TaskItem] = [:]

        for task in tasks {
            tasksByTitle[normalizedName(task.title)] = task
        }

        for task in TaskItem.mockOpenTasks {
            if let existingTask = tasksByTitle[normalizedName(task.title)] {
                existingTask.isComplete = false

                if isBlank(existingTask.notes) {
                    existingTask.notes = task.notes
                }
            } else {
                modelContext.insert(task)
            }
        }

        try? modelContext.save()
    }

    private func seedMockGoals() {
        let descriptor = FetchDescriptor<GoalItem>()
        let goals = (try? modelContext.fetch(descriptor)) ?? []
        var goalsByTitle: [String: GoalItem] = [:]

        for goal in goals {
            goalsByTitle[normalizedName(goal.title)] = goal
        }

        for goal in GoalItem.mockActiveGoals {
            if let existingGoal = goalsByTitle[normalizedName(goal.title)] {
                existingGoal.isComplete = false

                if isBlank(existingGoal.notes) {
                    existingGoal.notes = goal.notes
                }
            } else {
                modelContext.insert(goal)
            }
        }

        try? modelContext.save()
    }

    private func updatePacificGateClient(_ existingClient: Client, with client: Client) {
        if isBlank(existingClient.buildingName) {
            existingClient.buildingName = client.buildingName
        }

        if isBlank(existingClient.floor) {
            existingClient.floor = client.floor
        }

        if !existingClient.installAddress.localizedCaseInsensitiveContains(Client.pacificGateBuildingName) {
            existingClient.installAddress = client.installAddress
        }

        if existingClient.notes.localizedCaseInsensitiveContains("mock") || isBlank(existingClient.notes) {
            existingClient.notes = client.notes
        }

        updateServiceWorkflowFields(existingClient, with: client)
    }

    private func updateServiceWorkflowFields(_ existingClient: Client, with client: Client) {
        if isBlank(existingClient.customerPhone) {
            existingClient.customerPhone = client.customerPhone
        }

        if isBlank(existingClient.customerEmail) {
            existingClient.customerEmail = client.customerEmail
        }

        if existingClient.serviceType == ServiceRequestType.newInstall.rawValue &&
            client.serviceType != ServiceRequestType.newInstall.rawValue {
            existingClient.serviceType = client.serviceType
        }

        if existingClient.requestStatus == ServiceRequestStatus.newRequest.rawValue &&
            client.requestStatus != ServiceRequestStatus.newRequest.rawValue {
            existingClient.requestStatus = client.requestStatus
        }

        if isBlank(existingClient.serviceRequestSummary) {
            existingClient.serviceRequestSummary = client.serviceRequestSummary
        }

        if isBlank(existingClient.appointmentWindow) {
            existingClient.appointmentWindow = client.appointmentWindow
        }

        if isBlank(existingClient.accessNotes) {
            existingClient.accessNotes = client.accessNotes
        }

        if isBlank(existingClient.requestedDevices) {
            existingClient.requestedDevices = client.requestedDevices
        }

        if isBlank(existingClient.prepNotes) {
            existingClient.prepNotes = client.prepNotes
        }

        if isBlank(existingClient.supportNotes) {
            existingClient.supportNotes = client.supportNotes
        }

        if isBlank(existingClient.handoffNotes) {
            existingClient.handoffNotes = client.handoffNotes
        }
    }

    private func isBlank(_ value: String) -> Bool {
        value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func normalizedName(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private func demoFloorPlanTitle(for client: Client) -> String {
        "\(client.name) - \(LiDARFloorPlanLayout.demoScanName)"
    }

    private func restoreSelectedClientAndPreferredTab() {
        let clients = fetchClients()
        guard !clients.isEmpty else {
            return
        }

        if selectedClientName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
            !clients.contains(where: { normalizedName($0.name) == normalizedName(selectedClientName) }) {
            selectedClientName = preferredClient(from: clients)?.name ?? clients[0].name
        }

        guard let selectedClient = clients.first(where: { normalizedName($0.name) == normalizedName(selectedClientName) }) else {
            return
        }

        if hasSavedFloorPlan(for: selectedClient) {
            selectedTab = .floorPlan
        }
    }

    private func preferredClient(from clients: [Client]) -> Client? {
        clients.first { normalizedName($0.name) == normalizedName(Client.jonathanOsunaDemoClient.name) } ?? clients.first
    }

    private func fetchClients() -> [Client] {
        let descriptor = FetchDescriptor<Client>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    private func hasSavedFloorPlan(for client: Client) -> Bool {
        let descriptor = FetchDescriptor<LiDARScan>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)])
        let scans = (try? modelContext.fetch(descriptor)) ?? []
        let clientName = normalizedName(client.name)

        return scans.contains {
            normalizedName($0.clientName) == clientName &&
            ($0.hasCapturedRoom || $0.capturedRoomData != nil)
        }
    }
}

private enum IMNEXTMainTab: Hashable {
    case home
    case floorPlan
    case more
}

private struct MoreView: View {
    @Binding var selectedClientName: String
    let openSelectedClientInFloorPlan: () -> Void

    var body: some View {
        NavigationStack {
            List {
                Section("Current Customer") {
                    Button {
                        openSelectedClientInFloorPlan()
                    } label: {
                        MoreRow(
                            title: selectedClientName.isEmpty ? "Open AR / Floor Plan" : selectedClientName,
                            detail: "Return to the selected customer floor plan",
                            systemImage: "arkit",
                            tint: Color.brandOrange
                        )
                    }
                    .buttonStyle(.plain)
                }

                Section("Booking & Service") {
                    NavigationLink {
                        ClientListView()
                    } label: {
                        MoreRow(
                            title: "Customer Intake",
                            detail: "Requests, contact details, booking status, and prep notes",
                            systemImage: "person.text.rectangle.fill",
                            tint: Color.imnextHomeBlue
                        )
                    }

                    NavigationLink {
                        TasksView()
                    } label: {
                        MoreRow(
                            title: "Service Tasks",
                            detail: "Open task list and follow-up work",
                            systemImage: "checklist",
                            tint: Color.imnextStatusGreen
                        )
                    }

                    NavigationLink {
                        LivePortalView()
                    } label: {
                        MoreRow(
                            title: "Live Customer Portal",
                            detail: "Website profile, floor plans, and device orders",
                            systemImage: "person.crop.circle.badge.checkmark",
                            tint: Color.brandOrange
                        )
                    }

                    NavigationLink {
                        GoalsView()
                    } label: {
                        MoreRow(
                            title: "Goals",
                            detail: "Longer-term install and business goals",
                            systemImage: "target",
                            tint: Color.imnextPurple
                        )
                    }

                    NavigationLink {
                        JournalView()
                    } label: {
                        MoreRow(
                            title: "Journal",
                            detail: "General notes and personal tracking",
                            systemImage: "book.closed.fill",
                            tint: Color.imnextWarning
                        )
                    }
                }

                Section("Install Tools") {
                    NavigationLink {
                        InstallerSetupView()
                    } label: {
                        MoreRow(
                            title: "Appointment Prep",
                            detail: "HomeKit handoff and step-by-step installer checklist",
                            systemImage: "wrench.and.screwdriver.fill",
                            tint: Color.brandOrange
                        )
                    }

                    NavigationLink {
                        TestInstallView()
                    } label: {
                        MoreRow(
                            title: "Network Scan",
                            detail: "Find smart-home accessories on-site",
                            systemImage: "network",
                            tint: Color.imnextHomeBlue
                        )
                    }

                    NavigationLink {
                        TroubleshootView()
                    } label: {
                        MoreRow(
                            title: "Support",
                            detail: "Support clarity, HomeKit health, and device checks",
                            systemImage: "exclamationmark.triangle.fill",
                            tint: Color.imnextWarning
                        )
                    }
                }

                Section("Admin") {
                    NavigationLink {
                        AdminPortalView()
                    } label: {
                        MoreRow(
                            title: "Backend Admin",
                            detail: "Login to view leads, clients, jobs, devices, notes, and account references",
                            systemImage: "lock.shield.fill",
                            tint: Color.brandOrange
                        )
                    }

                    NavigationLink {
                        StaffListView()
                    } label: {
                        MoreRow(
                            title: "Staff",
                            detail: "Installer and team records",
                            systemImage: "person.2.fill",
                            tint: Color.imnextStatusGreen
                        )
                    }

                    NavigationLink {
                        SettingsView()
                    } label: {
                        MoreRow(
                            title: "Settings",
                            detail: "Appearance and app preferences",
                            systemImage: "gearshape.fill",
                            tint: Color.imnextSecondaryText
                        )
                    }
                }
            }
            .listStyle(.insetGrouped)
            .imnextWhiteScreen()
            .navigationTitle("More")
            .imnextNavigationBar()
        }
    }
}

private struct MoreRow: View {
    let title: String
    let detail: String
    let systemImage: String
    let tint: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.headline.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 30, height: 30)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.imnextPrimaryText)

                Text(detail)
                    .font(.caption)
                    .foregroundStyle(Color.imnextSecondaryText)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 3)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Client.self, SmartHomeDevice.self, StaffMember.self, TaskItem.self, GoalItem.self, LiDARScan.self, LiDARProductPlacement.self], inMemory: true)
}
