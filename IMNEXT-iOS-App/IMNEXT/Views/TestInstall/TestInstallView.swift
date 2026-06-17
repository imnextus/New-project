import SwiftData
import SwiftUI

struct TestInstallView: View {
    @Query(sort: \Client.name) private var clients: [Client]
    @StateObject private var scanner = NetworkAccessoryScanner()
    @State private var selectedClientName = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    clientCard
                    scanCard
                    serviceCard
                    resultsSection
                }
                .padding(20)
            }
            .imnextAppBackground()
            .navigationTitle("Test Install")
            .imnextNavigationBar()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Test Install")
                .font(.largeTitle.bold())
                .foregroundStyle(Color.brandOrange)

            Text("Scan the current network for existing smart home accessories before changing a client setup.")
                .font(.body)
                .foregroundStyle(Color.imnextSecondaryText)
        }
    }

    @ViewBuilder
    private var clientCard: some View {
        if !clients.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Label("Client", systemImage: "person.crop.circle")
                    .font(.headline)

                Picker("Client", selection: $selectedClientName) {
                    Text("Not Selected").tag("")

                    ForEach(clients) { client in
                        Text(client.name).tag(client.name)
                    }
                }
                .pickerStyle(.menu)

                if let selectedClient {
                    Text(clientLocationSummary(selectedClient))
                        .font(.subheadline)
                        .foregroundStyle(Color.imnextSecondaryText)
                }
            }
            .padding()
            .background(Color.imnextCardBackground, in: RoundedRectangle(cornerRadius: 16))
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.brandOrange.opacity(0.22), lineWidth: 1)
            }
        }
    }

    private var scanCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Network Scan", systemImage: "network")
                        .font(.headline)

                    Text(scanner.statusMessage)
                        .font(.subheadline)
                        .foregroundStyle(Color.imnextSecondaryText)
                }

                Spacer()

                Text("\(scanner.discoveries.count)")
                    .font(.title.bold())
                    .foregroundStyle(Color.brandOrange)
            }

            if scanner.isScanning {
                ProgressView()
                    .tint(Color.brandOrange)
            }

            Button {
                scanner.isScanning ? scanner.stopScan() : scanner.startScan()
            } label: {
                Label(scanner.isScanning ? "Stop Scan" : "Start Scan", systemImage: scanner.isScanning ? "stop.circle.fill" : "dot.radiowaves.left.and.right")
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

    private var serviceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Accessory Types", systemImage: "sensor.tag.radiowaves.forward.fill")
                .font(.headline)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 10)], alignment: .leading, spacing: 10) {
                ForEach(SmartHomeBonjourService.allCases) { service in
                    Text(service.displayName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.brandOrange)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.imnextAccentBackground, in: RoundedRectangle(cornerRadius: 8))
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

    @ViewBuilder
    private var resultsSection: some View {
        if scanner.discoveries.isEmpty {
            EmptyStateView(
                systemImage: "wifi.router",
                title: "No Accessories Found",
                message: scanner.isScanning ? "Scanning the current network." : "Start a scan while connected to the client's Wi-Fi."
            )
        } else {
            VStack(alignment: .leading, spacing: 14) {
                Text("Discovered Accessories")
                    .font(.headline)

                ForEach(scanner.discoveries) { discovery in
                    NetworkAccessoryRow(discovery: discovery)
                }
            }
        }
    }

    private var selectedClient: Client? {
        clients.first { $0.name == selectedClientName }
    }

    private func clientLocationSummary(_ client: Client) -> String {
        [client.buildingName, client.floor, client.installAddress]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " • ")
    }
}

private struct NetworkAccessoryRow: View {
    let discovery: NetworkAccessoryDiscovery

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(discovery.name)
                        .font(.headline)

                    Text(discovery.serviceName)
                        .font(.subheadline)
                        .foregroundStyle(Color.brandOrange)
                }

                Spacer()

                Image(systemName: "checkmark.seal.fill")
                    .foregroundStyle(Color.brandOrange)
            }

            Label(discovery.serviceType, systemImage: "tag")
                .font(.caption)
                .foregroundStyle(Color.imnextSecondaryText)

            Label(discovery.interfaceName, systemImage: "wifi")
                .font(.caption)
                .foregroundStyle(Color.imnextSecondaryText)
        }
        .padding()
        .background(Color.imnextCardBackground, in: RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.brandOrange.opacity(0.18), lineWidth: 1)
        }
    }
}

#Preview {
    TestInstallView()
        .modelContainer(for: [Client.self, SmartHomeDevice.self], inMemory: true)
}
