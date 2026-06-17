import HomeKit
import SwiftUI

struct HomeKitSetupView: View {
    @StateObject private var homeKitManager = HomeKitSetupManager()
    @StateObject private var wifiCredentialManager = HomeWiFiCredentialManager()
    @AppStorage("imnextBusinessAppleAccountEmail") private var businessAppleAccountEmail = ""

    @State private var clientNetworkName = ""
    @State private var clientNetworkPassword = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                connectionCard
                setupPackageCard
                homesSection
            }
            .padding(20)
        }
        .imnextAppBackground()
        .navigationTitle("HomeKit Setup")
        .imnextNavigationBar()
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("HomeKit")
                .font(.largeTitle.bold())
                .foregroundStyle(Color.brandOrange)

            Text("Connect Apple Home data during an install so homes, rooms, and accessories can be checked in one place.")
                .font(.body)
                .foregroundStyle(Color.imnextSecondaryText)
        }
    }

    private var connectionCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Configuration Access", systemImage: "house.badge.wifi")
                .font(.headline)

            Text(homeKitManager.statusMessage)
                .font(.subheadline)
                .foregroundStyle(Color.imnextSecondaryText)

            Button {
                homeKitManager.requestAccess()
            } label: {
                Label(homeKitManager.hasRequestedAccess ? "Refresh HomeKit" : "Connect HomeKit", systemImage: "link.circle.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(Color.brandOrange)
        }
        .padding()
        .background(Color.imnextCardBackground, in: RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.brandOrange.opacity(0.22), lineWidth: 1)
        }
    }

    private var setupPackageCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Setup Package", systemImage: "shippingbox.fill")
                .font(.headline)

            SetupPackageRow(item: HomeKitSetupPackage.homeAccess)
            homeAccessPackage
            SetupPackageRow(item: HomeKitSetupPackage.rooms)
            SetupPackageRow(item: HomeKitSetupPackage.accessories)
            SetupPackageRow(item: HomeKitSetupPackage.handoff)
            handoffPackage
        }
        .padding()
        .background(Color.imnextAccentBackground, in: RoundedRectangle(cornerRadius: 16))
    }

    private var homeAccessPackage: some View {
        VStack(alignment: .leading, spacing: 14) {
            businessAppleAccountFields

            Divider()

            secureWiFiFields
        }
        .padding()
        .background(Color.imnextCardBackground, in: RoundedRectangle(cornerRadius: 14))
        .overlay {
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.brandOrange.opacity(0.16), lineWidth: 1)
        }
    }

    private var businessAppleAccountFields: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Business Apple Account", systemImage: "person.badge.key.fill")
                .font(.subheadline.weight(.semibold))

            TextField("business@example.com", text: $businessAppleAccountEmail)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textFieldStyle(.roundedBorder)

            Label("Home access uses the Apple Account signed into iCloud and Home on this iPhone.", systemImage: "person.crop.circle.badge.checkmark")
                .font(.caption)
                .foregroundStyle(Color.imnextSecondaryText)
        }
    }

    private var secureWiFiFields: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Client Wi-Fi Access", systemImage: "wifi.router.fill")
                .font(.subheadline.weight(.semibold))

            TextField("Wi-Fi network name", text: $clientNetworkName)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textFieldStyle(.roundedBorder)

            SecureField("Wi-Fi password", text: $clientNetworkPassword)
                .textContentType(.password)
                .textFieldStyle(.roundedBorder)

            Button {
                saveAndConnectToClientWiFi()
            } label: {
                Label(wifiCredentialManager.isConnecting ? "Connecting..." : "Save Securely & Connect", systemImage: "lock.shield.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(Color.brandOrange)
            .disabled(!canSaveWiFiPackage || wifiCredentialManager.isConnecting)

            if wifiCredentialManager.hasSavedCredentials {
                HStack {
                    Label("Saved network: \(wifiCredentialManager.savedNetworkName)", systemImage: "wifi")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.imnextPrimaryText)

                    Spacer()

                    Button {
                        wifiCredentialManager.connectToSavedNetwork()
                    } label: {
                        Label("Reconnect", systemImage: "arrow.triangle.2.circlepath")
                    }
                    .font(.caption.weight(.semibold))
                    .buttonStyle(.borderless)
                    .disabled(wifiCredentialManager.isConnecting)
                }
            }

            Text(wifiCredentialManager.statusMessage)
                .font(.caption)
                .foregroundStyle(Color.imnextSecondaryText)
        }
    }

    private var handoffPackage: some View {
        VStack(alignment: .leading, spacing: 10) {
            if homeKitManager.homes.isEmpty {
                Label("Connect HomeKit before handoff.", systemImage: "house.slash")
                    .font(.caption)
                    .foregroundStyle(Color.imnextSecondaryText)
            } else {
                ForEach(homeKitManager.homes, id: \.uniqueIdentifier) { home in
                    Button {
                        homeKitManager.startHandoff(for: home, wifiManager: wifiCredentialManager)
                    } label: {
                        Label("Handoff \(home.name)", systemImage: "person.crop.circle.badge.minus")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(Color.brandOrange)
                }
            }

            Text(homeKitManager.handoffStatusMessage)
                .font(.caption)
                .foregroundStyle(Color.imnextSecondaryText)
        }
        .padding()
        .background(Color.imnextCardBackground, in: RoundedRectangle(cornerRadius: 14))
        .overlay {
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.brandOrange.opacity(0.16), lineWidth: 1)
        }
    }

    @ViewBuilder
    private var homesSection: some View {
        if homeKitManager.homes.isEmpty {
            EmptyStateView(
                systemImage: "house",
                title: "No Homes Loaded",
                message: "Connect HomeKit to load available homes, rooms, and accessories."
            )
        } else {
            VStack(alignment: .leading, spacing: 14) {
                Text("Homes")
                    .font(.headline)

                ForEach(homeKitManager.homes, id: \.uniqueIdentifier) { home in
                    HomeKitHomeCard(home: home)
                }
            }
        }
    }

    private var canSaveWiFiPackage: Bool {
        !clientNetworkName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !clientNetworkPassword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func saveAndConnectToClientWiFi() {
        wifiCredentialManager.saveAndConnect(
            networkName: clientNetworkName,
            password: clientNetworkPassword
        )
        clientNetworkPassword = ""
    }
}

private struct SetupPackageRow: View {
    let item: HomeKitSetupPackage

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: item.systemImage)
                .font(.title3)
                .foregroundStyle(Color.brandOrange)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.subheadline.weight(.semibold))

                Text(item.detail)
                    .font(.caption)
                    .foregroundStyle(Color.imnextSecondaryText)
            }
        }
    }
}

private struct HomeKitHomeCard: View {
    let home: HMHome

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(home.name, systemImage: "house.fill")
                    .font(.headline)

                Spacer()

                Text("\(home.accessories.count)")
                    .font(.headline)
                    .foregroundStyle(Color.brandOrange)
            }

            if home.rooms.isEmpty {
                Text("No rooms configured.")
                    .font(.subheadline)
                    .foregroundStyle(Color.imnextSecondaryText)
            } else {
                ForEach(home.rooms, id: \.uniqueIdentifier) { room in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(room.name)
                            .font(.subheadline.weight(.semibold))

                        let roomAccessories = accessories(in: room)
                        Text("\(roomAccessories.count) accessory\(roomAccessories.count == 1 ? "" : "ies")")
                            .font(.caption)
                            .foregroundStyle(Color.imnextSecondaryText)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .padding()
        .background(Color.imnextCardBackground, in: RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.brandOrange.opacity(0.18), lineWidth: 1)
        }
    }

    private func accessories(in room: HMRoom) -> [HMAccessory] {
        home.accessories.filter { $0.room?.uniqueIdentifier == room.uniqueIdentifier }
    }
}

private struct HomeKitSetupPackage: Identifiable {
    let id = UUID()
    let title: String
    let detail: String
    let systemImage: String

    static let homeAccess = HomeKitSetupPackage(
        title: "Home Access",
        detail: "Use the business Apple Account for the Home invite and let the client enter Wi-Fi privately.",
        systemImage: "house.lodge.fill"
    )

    static let rooms = HomeKitSetupPackage(
        title: "Rooms",
        detail: "Match each room name to the install plan before pairing devices.",
        systemImage: "rectangle.3.group.fill"
    )

    static let accessories = HomeKitSetupPackage(
        title: "Accessories",
        detail: "Pair and verify cameras, sensors, locks, switches, and hubs.",
        systemImage: "switch.2"
    )

    static let handoff = HomeKitSetupPackage(
        title: "Handoff",
        detail: "Clear install access and review Home members before the project is complete.",
        systemImage: "person.badge.key.fill"
    )
}

#Preview {
    NavigationStack {
        HomeKitSetupView()
    }
}
