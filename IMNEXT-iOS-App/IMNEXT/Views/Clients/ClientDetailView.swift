import SwiftUI
import SwiftData

struct ClientDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var client: Client
    @Query(sort: \LiDARScan.updatedAt, order: .reverse) private var roomScans: [LiDARScan]

    @State private var selectedTab: ClientDetailTab = .intake
    @State private var newDeviceName = ""
    @State private var newDeviceType = ""
    @State private var newDeviceHomeKitCode = ""
    @State private var newDeviceNotes = ""
    @State private var activeRoomScanLaunch: ClientRoomScanLaunch?

    var body: some View {
        Form {
            Section {
                Picker("Client profile tab", selection: $selectedTab) {
                    ForEach(ClientDetailTab.allCases) { tab in
                        Text(tab.title).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }

            switch selectedTab {
            case .intake:
                intakeSections
            case .prep:
                prepSections
            case .support:
                supportSections
            case .scanRoom:
                scanRoomSections
            }
        }
        .navigationTitle(client.name.isEmpty ? "Client Details" : client.name)
        .navigationBarTitleDisplayMode(.inline)
        .imnextWhiteScreen()
        .imnextNavigationBar()
        .tint(Color.brandOrange)
        .fullScreenCover(item: $activeRoomScanLaunch) { launch in
            NavigationStack {
                LiDARScanWorkspaceView(
                    scan: launch.scan,
                    startsScanning: launch.startsScanning
                )
            }
        }
    }

    @ViewBuilder
    private var intakeSections: some View {
        WorkflowChecklistSection(
            title: "Intake Progress",
            completedText: client.intakeCompletionText,
            items: client.intakeChecklist
        )

        Section("Customer") {
            TextField("Customer name", text: $client.name)
                .textInputAutocapitalization(.words)

            TextField("Phone", text: $client.customerPhone)
                .keyboardType(.phonePad)
                .textContentType(.telephoneNumber)

            TextField("Email", text: $client.customerEmail)
                .keyboardType(.emailAddress)
                .textContentType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }

        Section("Service Request") {
            Picker("Service type", selection: $client.serviceType) {
                ForEach(ServiceRequestType.allCases) { type in
                    Text(type.rawValue).tag(type.rawValue)
                }
            }

            Picker("Request status", selection: $client.requestStatus) {
                ForEach(ServiceRequestStatus.allCases) { status in
                    Text(status.rawValue).tag(status.rawValue)
                }
            }

            TextField("What paid work is needed?", text: $client.serviceRequestSummary, axis: .vertical)
                .textInputAutocapitalization(.sentences)
                .lineLimit(3...6)
        }

        Section("Service Location") {
            TextField("Install address", text: $client.installAddress, axis: .vertical)
                .textInputAutocapitalization(.words)
                .lineLimit(2...4)

            TextField("Building name", text: $client.buildingName)
                .textInputAutocapitalization(.words)

            TextField("Floor", text: $client.floor)
                .textInputAutocapitalization(.words)
        }
    }

    @ViewBuilder
    private var prepSections: some View {
        WorkflowChecklistSection(
            title: "Appointment Prep",
            completedText: client.appointmentCompletionText,
            items: client.appointmentChecklist
        )

        Section("Appointment") {
            TextField("Appointment window", text: $client.appointmentWindow, axis: .vertical)
                .textInputAutocapitalization(.sentences)
                .lineLimit(2...4)

            TextField("Access, parking, gate, or lobby notes", text: $client.accessNotes, axis: .vertical)
                .textInputAutocapitalization(.sentences)
                .lineLimit(3...6)
        }

        Section("Network") {
            TextField("Wi-Fi network name", text: $client.wifiNetworkName)
                .textInputAutocapitalization(.never)

            TextField("Router model", text: $client.routerModel)
                .textInputAutocapitalization(.words)
        }

        Section("Device Plan") {
            TextField("Requested devices or rooms", text: $client.requestedDevices, axis: .vertical)
                .textInputAutocapitalization(.sentences)
                .lineLimit(3...6)
        }

        Section("Tracked HomeKit Devices") {
            if sortedDevices.isEmpty {
                Text("No devices added yet.")
                    .foregroundStyle(Color.imnextSecondaryText)
            } else {
                ForEach(sortedDevices) { device in
                    DeviceRowView(device: device)
                }
                .onDelete(perform: deleteDevices)
            }

            VStack(alignment: .leading, spacing: 12) {
                TextField("Device name", text: $newDeviceName)
                    .textInputAutocapitalization(.words)

                TextField("Device type", text: $newDeviceType)
                    .textInputAutocapitalization(.words)

                TextField("HomeKit setup code", text: $newDeviceHomeKitCode)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.numbersAndPunctuation)

                TextField("Device notes", text: $newDeviceNotes, axis: .vertical)
                    .lineLimit(2...4)

                Button {
                    addDevice()
                } label: {
                    Label("Add Device", systemImage: "plus.circle.fill")
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.brandOrange)
                .disabled(!canAddDevice)
            }
            .padding(.vertical, 4)
        }

        Section("Installer Prep Notes") {
            TextField("What should be packed, checked, or confirmed before arrival?", text: $client.prepNotes, axis: .vertical)
                .textInputAutocapitalization(.sentences)
                .lineLimit(4...8)
        }
    }

    @ViewBuilder
    private var supportSections: some View {
        WorkflowChecklistSection(
            title: "Support Clarity",
            completedText: client.supportCompletionText,
            items: client.supportChecklist
        )

        Section("Support") {
            TextField("Support concern or success criteria", text: $client.supportNotes, axis: .vertical)
                .textInputAutocapitalization(.sentences)
                .lineLimit(4...8)

            TextField("Client handoff notes", text: $client.handoffNotes, axis: .vertical)
                .textInputAutocapitalization(.sentences)
                .lineLimit(4...8)

            TextField("Final install notes", text: $client.installNotes, axis: .vertical)
                .textInputAutocapitalization(.sentences)
                .lineLimit(5...10)
        }

        Section("General Notes") {
            TextField("General client notes", text: $client.notes, axis: .vertical)
                .textInputAutocapitalization(.sentences)
                .lineLimit(4...8)
        }
    }

    @ViewBuilder
    private var scanRoomSections: some View {
        Section("Whole-Home LiDAR Scan") {
            if !client.installAddress.trimmed.isEmpty {
                Label(client.installAddress, systemImage: "mappin.and.ellipse")
                    .font(.subheadline)
                    .foregroundStyle(Color.imnextSecondaryText)
            }

            Text("Start with one continuous scan. Separate the rooms after the capture is finished.")
                .font(.subheadline)
                .foregroundStyle(Color.imnextSecondaryText)

            Button {
                startWholeHomeScan()
            } label: {
                Label("Start Whole-Home Scan", systemImage: "camera.viewfinder")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(Color.brandOrange)
        }

        Section("Saved Whole-Home Scans") {
            if clientRoomScans.isEmpty {
                Text("No whole-home scans saved for this client yet.")
                    .foregroundStyle(Color.imnextSecondaryText)
            } else {
                ForEach(clientRoomScans) { scan in
                    Button {
                        activeRoomScanLaunch = ClientRoomScanLaunch(scan: scan)
                    } label: {
                        ClientRoomScanRow(scan: scan)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var sortedDevices: [SmartHomeDevice] {
        client.devices.sorted { $0.createdAt < $1.createdAt }
    }

    private var clientRoomScans: [LiDARScan] {
        let clientName = scanClientName.normalizedForClientScan

        return roomScans.filter {
            $0.clientName.normalizedForClientScan == clientName
        }
    }

    private var canAddDevice: Bool {
        !newDeviceName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var scanClientName: String {
        client.name.trimmed.isEmpty ? "Unnamed Client" : client.name.trimmed
    }

    private func addDevice() {
        let device = SmartHomeDevice(
            name: newDeviceName.trimmed,
            deviceType: newDeviceType.trimmed,
            homeKitSetupCode: newDeviceHomeKitCode.trimmed,
            notes: newDeviceNotes.trimmed,
            client: client
        )

        client.devices.append(device)
        modelContext.insert(device)
        clearDeviceForm()
    }

    private func deleteDevices(at offsets: IndexSet) {
        let devices = sortedDevices

        for index in offsets {
            modelContext.delete(devices[index])
        }
    }

    private func clearDeviceForm() {
        newDeviceName = ""
        newDeviceType = ""
        newDeviceHomeKitCode = ""
        newDeviceNotes = ""
    }

    private func startWholeHomeScan() {
        let scan = LiDARScan(
            title: "\(scanClientName) - Whole Home Scan",
            clientName: scanClientName,
            clientAddress: client.installAddress,
            roomName: "Whole Home",
            notes: client.installNotes
        )

        modelContext.insert(scan)
        try? modelContext.save()
        activeRoomScanLaunch = ClientRoomScanLaunch(scan: scan, startsScanning: true)
    }
}

private enum ClientDetailTab: String, CaseIterable, Identifiable {
    case intake
    case prep
    case support
    case scanRoom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .intake:
            "Intake"
        case .prep:
            "Prep"
        case .support:
            "Support"
        case .scanRoom:
            "LiDAR"
        }
    }
}

private struct WorkflowChecklistSection: View {
    let title: String
    let completedText: String
    let items: [ClientWorkflowChecklistItem]

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(Color.imnextPrimaryText)

                    Spacer()

                    Text(completedText)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Color.brandOrange)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(Color.imnextAccentBackground, in: Capsule())
                }

                ForEach(items) { item in
                    Label(item.title, systemImage: item.isComplete ? "checkmark.circle.fill" : "circle")
                        .font(.subheadline)
                        .foregroundStyle(item.isComplete ? Color.imnextPrimaryText : Color.imnextSecondaryText)
                }
            }
            .padding(.vertical, 4)
        }
    }
}

private struct ClientRoomScanLaunch: Identifiable {
    let scan: LiDARScan
    var startsScanning = false

    var id: UUID {
        scan.id
    }
}

private struct ClientRoomScanRow: View {
    let scan: LiDARScan

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(scan.roomName)
                        .font(.headline)
                        .foregroundStyle(Color.imnextPrimaryText)

                    Text(scan.hasCapturedRoom ? "Captured whole-home scan" : "Draft whole-home scan")
                        .font(.subheadline)
                        .foregroundStyle(Color.imnextSecondaryText)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.imnextSecondaryText)
            }

            HStack(spacing: 12) {
                Label("\(scan.wallCount) walls", systemImage: "square.split.bottomrightquarter")
                Label(scan.roomSectionSummary, systemImage: "rectangle.3.group.fill")
            }
            .font(.caption)
            .foregroundStyle(Color.brandOrange)
        }
        .padding(.vertical, 4)
    }
}

private struct DeviceRowView: View {
    let device: SmartHomeDevice

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(device.name)
                .font(.headline)

            if !device.deviceType.isEmpty {
                Text(device.deviceType)
                    .font(.subheadline)
                    .foregroundStyle(Color.imnextSecondaryText)
            }

            if !device.homeKitSetupCode.isEmpty {
                Label(device.homeKitSetupCode, systemImage: "qrcode")
                    .font(.caption)
                    .foregroundStyle(Color.brandOrange)
            }

            if !device.notes.isEmpty {
                Text(device.notes)
                    .font(.caption)
                    .foregroundStyle(Color.imnextSecondaryText)
            }
        }
        .padding(.vertical, 4)
    }
}

private extension String {
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var normalizedForClientScan: String {
        trimmed.lowercased()
    }
}

#Preview {
    NavigationStack {
        ClientDetailView(
            client: Client(
                name: "Sample Client",
                notes: "Prefers text updates.",
                installAddress: "123 Main Street",
                buildingName: Client.pacificGateBuildingName,
                floor: "Floor 12",
                customerPhone: "(619) 555-0199",
                customerEmail: "sample@example.com",
                serviceType: ServiceRequestType.newInstall.rawValue,
                requestStatus: ServiceRequestStatus.booked.rawValue,
                serviceRequestSummary: "Install a porch camera and living room sensor.",
                appointmentWindow: "Tomorrow, 9:00 AM - 11:00 AM",
                accessNotes: "Use the guest parking garage.",
                wifiNetworkName: "Home WiFi",
                routerModel: "Eero Pro 6",
                requestedDevices: "Porch camera and living room sensor",
                prepNotes: "Bring ladder and adhesive mounts.",
                supportNotes: "Customer wants alert settings reviewed.",
                handoffNotes: "Review live view and notifications before leaving.",
                installNotes: "Installed living room and porch devices.",
                devices: [
                    SmartHomeDevice(name: "Porch Camera", deviceType: "Camera", homeKitSetupCode: "111-22-333")
                ]
            )
        )
    }
    .modelContainer(for: [Client.self, SmartHomeDevice.self, LiDARScan.self, LiDARProductPlacement.self], inMemory: true)
}
