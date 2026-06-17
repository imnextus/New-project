import SwiftUI

struct ClientRowView: View {
    let client: Client

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: rowIcon)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(Color.brandOrange)
                    .frame(width: 36, height: 36)
                    .background(Color.imnextAccentBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(client.name)
                        .font(.headline)
                        .foregroundStyle(Color.imnextPrimaryText)
                        .lineLimit(1)

                    if !buildingSummary.isEmpty {
                        Text(buildingSummary)
                            .font(.subheadline)
                            .foregroundStyle(Color.imnextSecondaryText)
                            .lineLimit(1)
                    }
                }

                Spacer()

                ClientRequestStatusPill(status: client.requestStatusValue)
            }

            if !client.serviceRequestSummary.trimmed.isEmpty {
                Text(client.serviceRequestSummary)
                    .font(.subheadline)
                    .foregroundStyle(Color.imnextPrimaryText)
                    .lineLimit(2)
            }

            if !client.serviceLocationSummary.isEmpty {
                Label(client.serviceLocationSummary, systemImage: "mappin.and.ellipse")
                    .font(.caption)
                    .foregroundStyle(Color.imnextSecondaryText)
                    .lineLimit(2)
            }

            LazyVGrid(columns: pillColumns, alignment: .leading, spacing: 8) {
                ClientStatusPill(title: client.serviceTypeValue.rawValue, systemImage: "briefcase", tint: Color.brandOrange)

                if !client.appointmentWindow.trimmed.isEmpty {
                    ClientStatusPill(title: client.appointmentWindow, systemImage: "calendar", tint: Color.imnextHomeBlue)
                }

                if !client.wifiNetworkName.isEmpty {
                    ClientStatusPill(title: client.wifiNetworkName, systemImage: "wifi", tint: Color.brandOrange)
                }

                if !client.devices.isEmpty {
                    ClientStatusPill(title: "\(client.devices.count) devices", systemImage: "switch.2", tint: Color.imnextStatusGreen)
                }

                if setupCodeCount > 0 {
                    ClientStatusPill(title: "\(setupCodeCount) codes", systemImage: "qrcode", tint: Color.imnextPurple)
                }
            }

            Text(client.nextServiceStep)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.imnextPrimaryText)
                .lineLimit(1)

            if !client.notes.trimmed.isEmpty {
                Text(client.notes)
                    .font(.caption)
                    .foregroundStyle(Color.imnextSecondaryText)
                    .lineLimit(2)
            }
        }
        .padding(14)
        .background(Color.imnextCardBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.imnextBorder.opacity(0.72), lineWidth: 1)
        }
    }

    private var buildingSummary: String {
        [client.buildingName, client.floor]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " • ")
    }

    private var setupCodeCount: Int {
        client.devices.filter { !$0.homeKitSetupCode.trimmed.isEmpty }.count
    }

    private var rowIcon: String {
        switch client.serviceTypeValue {
        case .consultation:
            return "person.text.rectangle"
        case .newInstall:
            return "house.badge.plus"
        case .troubleshooting:
            return "wrench.and.screwdriver.fill"
        case .upgrade:
            return "arrow.up.circle.fill"
        case .supportVisit:
            return "checkmark.shield.fill"
        }
    }

    private var pillColumns: [GridItem] {
        [GridItem(.adaptive(minimum: 112), spacing: 8, alignment: .leading)]
    }
}

private struct ClientRequestStatusPill: View {
    let status: ServiceRequestStatus

    var body: some View {
        Text(status.rawValue)
            .font(.caption.weight(.bold))
            .foregroundStyle(tint)
            .lineLimit(1)
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(tint.opacity(0.14), in: Capsule())
    }

    private var tint: Color {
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
            return Color.imnextStatusGreen
        }
    }
}

private struct ClientStatusPill: View {
    let title: String
    let systemImage: String
    let tint: Color

    var body: some View {
        Label(title, systemImage: systemImage)
            .font(.caption.weight(.semibold))
            .foregroundStyle(tint)
            .lineLimit(1)
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(tint.opacity(0.12), in: Capsule())
    }
}

private extension String {
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

#Preview {
    let client = Client(
        name: "Sample Client",
        notes: "Needs follow-up next week.",
        installAddress: "123 Main Street",
        buildingName: Client.pacificGateBuildingName,
        floor: "Floor 12",
        serviceType: ServiceRequestType.newInstall.rawValue,
        requestStatus: ServiceRequestStatus.readyToBook.rawValue,
        serviceRequestSummary: "Install a porch camera and living room sensor.",
        appointmentWindow: "Ready for weekday afternoon booking",
        wifiNetworkName: "Home WiFi"
    )

    return List {
        ClientRowView(client: client)
    }
}
