import SwiftData
import SwiftUI

struct DashboardView: View {
    @Query(sort: \Client.createdAt, order: .reverse) private var clients: [Client]
    @Query(sort: \LiDARScan.updatedAt, order: .reverse) private var scans: [LiDARScan]

    @Binding var selectedClientName: String
    let onOpenClient: (Client) -> Void

    @State private var isShowingClientPicker = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    ServicePipelineOverviewCard(clients: clients)

                    if let client = currentClient {
                        CurrentClientHomeCard(
                            client: client,
                            savedScan: savedFloorPlan(for: client),
                            deviceCount: client.devices.count
                        )

                        NavigationLink {
                            ClientDetailView(client: client)
                        } label: {
                            Label("Open Service Request", systemImage: "person.text.rectangle.fill")
                        }
                        .imnextPrimaryActionButton()

                        Button {
                            open(client)
                        } label: {
                            Label(floorPlanActionTitle(for: client), systemImage: floorPlanActionIcon(for: client))
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                        .tint(Color.brandOrange)

                        Button {
                            isShowingClientPicker = true
                        } label: {
                            Text("Change Customer")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                        .tint(Color.brandOrange)
                    } else {
                        EmptyStateView(
                            systemImage: "house.badge.plus",
                            title: "No Customer Selected",
                            message: "Add a service request from More, then use Home to book, prepare, and complete the job."
                        )
                        .frame(minHeight: 320)
                    }
                }
                .padding(20)
            }
            .imnextAppBackground()
            .navigationTitle("Home")
            .navigationBarTitleDisplayMode(.inline)
            .imnextNavigationBar()
            .sheet(isPresented: $isShowingClientPicker) {
                ClientPickerSheet(
                    clients: clients,
                    selectedClientName: $selectedClientName
                )
            }
            .onAppear(perform: selectDefaultClientIfNeeded)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("IMNEXT")
                .font(.system(.largeTitle, design: .rounded).weight(.bold))
                .foregroundStyle(Color.imnextPrimaryText)

            Text("HomeKit service workspace for booking, preparing, and completing paid work.")
                .font(.subheadline)
                .foregroundStyle(Color.imnextSecondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var currentClient: Client? {
        if let selectedClient = clients.first(where: { $0.name.normalizedForDashboard == selectedClientName.normalizedForDashboard }) {
            return selectedClient
        }

        return clients.first
    }

    private func selectDefaultClientIfNeeded() {
        guard selectedClientName.trimmed.isEmpty, let currentClient else {
            return
        }

        selectedClientName = currentClient.name
    }

    private func open(_ client: Client) {
        selectedClientName = client.name
        onOpenClient(client)
    }

    private func floorPlanActionTitle(for client: Client) -> String {
        savedFloorPlan(for: client) == nil ? "Start LiDAR Scan" : "Open AR / Floor Plan"
    }

    private func floorPlanActionIcon(for client: Client) -> String {
        savedFloorPlan(for: client) == nil ? "camera.viewfinder" : "arkit"
    }

    private func savedFloorPlan(for client: Client) -> LiDARScan? {
        let clientName = client.name.normalizedForDashboard

        return scans.first {
            $0.clientName.normalizedForDashboard == clientName &&
            ($0.hasCapturedRoom || $0.capturedRoomData != nil)
        }
    }
}

private struct ServicePipelineOverviewCard: View {
    let clients: [Client]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Service Pipeline")
                        .font(.headline)
                        .foregroundStyle(Color.imnextPrimaryText)

                    Text("Focus on the customers most likely to book or need prep.")
                        .font(.subheadline)
                        .foregroundStyle(Color.imnextSecondaryText)
                }

                Spacer()

                Image(systemName: "briefcase.fill")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(Color.imnextOnAccent)
                    .frame(width: 38, height: 38)
                    .background(Color.brandOrange, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 132), spacing: 10)], spacing: 10) {
                ServicePipelineMetric(
                    title: "Intake",
                    value: openIntakeCount,
                    systemImage: "person.text.rectangle",
                    tint: Color.brandOrange
                )

                ServicePipelineMetric(
                    title: "Ready",
                    value: readyToBookCount,
                    systemImage: "calendar.badge.checkmark",
                    tint: Color.imnextStatusGreen
                )

                ServicePipelineMetric(
                    title: "Booked",
                    value: bookedCount,
                    systemImage: "calendar",
                    tint: Color.imnextHomeBlue
                )

                ServicePipelineMetric(
                    title: "Support",
                    value: supportCount,
                    systemImage: "wrench.adjustable.fill",
                    tint: Color.imnextWarning
                )
            }
        }
        .padding(16)
        .background(Color.imnextCardBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.imnextBorder.opacity(0.72), lineWidth: 1)
        }
    }

    private var openIntakeCount: Int {
        clients.filter {
            $0.requestStatusValue == .newRequest ||
            $0.intakeCompletionCount < $0.intakeChecklist.count
        }.count
    }

    private var readyToBookCount: Int {
        clients.filter { $0.requestStatusValue == .readyToBook }.count
    }

    private var bookedCount: Int {
        clients.filter { [.booked, .prepNeeded, .inProgress].contains($0.requestStatusValue) }.count
    }

    private var supportCount: Int {
        clients.filter { $0.requestStatusValue == .supportFollowUp }.count
    }
}

private struct ServicePipelineMetric: View {
    let title: String
    let value: Int
    let systemImage: String
    let tint: Color

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 26, height: 26)

            VStack(alignment: .leading, spacing: 1) {
                Text("\(value)")
                    .font(.headline)
                    .foregroundStyle(Color.imnextPrimaryText)

                Text(title)
                    .font(.caption)
                    .foregroundStyle(Color.imnextSecondaryText)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct CurrentClientHomeCard: View {
    let client: Client
    let savedScan: LiDARScan?
    let deviceCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Current Customer")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.imnextSecondaryText)
                        .textCase(.uppercase)

                    Text(client.name)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(Color.imnextPrimaryText)
                        .lineLimit(2)

                    if !client.serviceLocationSummary.isEmpty {
                        Text(client.serviceLocationSummary)
                            .font(.subheadline)
                            .foregroundStyle(Color.imnextSecondaryText)
                            .lineLimit(3)
                    }
                }

                Spacer()

                ServiceStatusBadge(status: client.requestStatusValue)
            }

            Divider()

            VStack(alignment: .leading, spacing: 10) {
                HomeSummaryLine(
                    title: "Service",
                    value: "\(client.serviceTypeValue.rawValue) • \(client.requestStatusValue.rawValue)"
                )

                if !client.contactSummary.isEmpty {
                    HomeSummaryLine(
                        title: "Contact",
                        value: client.contactSummary
                    )
                }

                if !client.serviceRequestSummary.trimmed.isEmpty {
                    HomeSummaryLine(
                        title: "Request",
                        value: client.serviceRequestSummary
                    )
                }

                if !client.appointmentWindow.trimmed.isEmpty {
                    HomeSummaryLine(
                        title: "Appointment",
                        value: client.appointmentWindow
                    )
                }

                HomeSummaryLine(
                    title: "Next step",
                    value: client.nextServiceStep
                )

                if let savedScan {
                    HomeSummaryLine(
                        title: "Floor plan",
                        value: "\(savedScan.roomName) updated \(savedScan.updatedAt.formatted(date: .abbreviated, time: .omitted))"
                    )
                } else {
                    HomeSummaryLine(
                        title: "Floor plan",
                        value: "No saved LiDAR scan yet"
                    )
                }

                HomeSummaryLine(
                    title: "Devices",
                    value: deviceCount == 1 ? "1 accessory tracked" : "\(deviceCount) accessories tracked"
                )

                if !client.installNotes.trimmed.isEmpty {
                    HomeSummaryLine(
                        title: "Install notes",
                        value: client.installNotes
                    )
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.imnextCardBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.imnextBorder.opacity(0.72), lineWidth: 1)
        }
        .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct ServiceStatusBadge: View {
    let status: ServiceRequestStatus

    var body: some View {
        Text(status.rawValue)
            .font(.caption.weight(.bold))
            .foregroundStyle(status == .complete ? Color.imnextOnAccent : badgeColor)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                status == .complete ? Color.brandOrange : badgeColor.opacity(0.14),
                in: Capsule()
            )
    }

    private var badgeColor: Color {
        switch status {
        case .newRequest:
            return Color.brandOrange
        case .readyToBook:
            return Color.imnextStatusGreen
        case .booked:
            return Color.imnextHomeBlue
        case .prepNeeded:
            return Color.imnextWarning
        case .inProgress:
            return Color.imnextPurple
        case .supportFollowUp:
            return Color.red
        case .complete:
            return Color.brandOrange
        }
    }
}

private struct HomeSummaryLine: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.imnextSecondaryText)

            Text(value)
                .font(.subheadline)
                .foregroundStyle(Color.imnextPrimaryText)
                .lineLimit(2)
        }
    }
}

private struct ClientPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    let clients: [Client]
    @Binding var selectedClientName: String

    var body: some View {
        NavigationStack {
            List(clients) { client in
                Button {
                    selectedClientName = client.name
                    dismiss()
                } label: {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(client.name)
                                .font(.headline)
                                .foregroundStyle(Color.imnextPrimaryText)

                            Text(locationSummary(for: client))
                                .font(.subheadline)
                                .foregroundStyle(Color.imnextSecondaryText)
                                .lineLimit(2)
                        }

                        Spacer()

                        if selectedClientName.normalizedForDashboard == client.name.normalizedForDashboard {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Color.brandOrange)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .buttonStyle(.plain)
            }
            .listStyle(.insetGrouped)
            .imnextWhiteScreen()
            .navigationTitle("Choose Customer")
            .navigationBarTitleDisplayMode(.inline)
            .imnextNavigationBar()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .tint(Color.brandOrange)
        }
    }

    private func locationSummary(for client: Client) -> String {
        let summary = [client.buildingName, client.floor, client.installAddress]
            .map(\.trimmed)
            .filter { !$0.isEmpty }
            .joined(separator: " • ")

        return summary.isEmpty ? "No location saved" : summary
    }
}

private extension String {
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var normalizedForDashboard: String {
        trimmed.lowercased()
    }
}

#Preview {
    DashboardView(
        selectedClientName: .constant("Jonathan Osuna"),
        onOpenClient: { _ in }
    )
    .modelContainer(for: [Client.self, SmartHomeDevice.self, LiDARScan.self, LiDARProductPlacement.self], inMemory: true)
}
