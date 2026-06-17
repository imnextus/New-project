import SwiftUI

struct TroubleshootView: View {
    @StateObject private var troubleshootingManager: HomeTroubleshootingManager
    @StateObject private var scanner = NetworkAccessoryScanner()

    init(troubleshootingManager: HomeTroubleshootingManager = HomeTroubleshootingManager()) {
        _troubleshootingManager = StateObject(wrappedValue: troubleshootingManager)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    summaryCard
                    homeCheckCard
                    networkScanCard
                    diagnosticsContent
                }
                .padding(20)
            }
            .imnextAppBackground()
            .navigationTitle("Support")
            .imnextNavigationBar()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Support Clarity")
                .font(.largeTitle.bold())
                .foregroundStyle(Color.brandOrange)

            Text("Find HomeKit issues, compare network evidence, and decide what needs follow-up before or after paid work.")
                .font(.body)
                .foregroundStyle(Color.imnextSecondaryText)
        }
    }

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Apple Home Status", systemImage: "house.badge.wifi")
                        .font(.headline)

                    Text(lastCheckedText)
                        .font(.subheadline)
                        .foregroundStyle(Color.imnextSecondaryText)
                }

                Spacer()

                if troubleshootingManager.isChecking {
                    ProgressView()
                        .tint(Color.brandOrange)
                }
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: 10)], spacing: 10) {
                TroubleshootStatTile(
                    title: "No Response",
                    value: troubleshootingManager.summary.noResponseCount,
                    color: .red,
                    systemImage: "exclamationmark.triangle.fill"
                )

                TroubleshootStatTile(
                    title: "Review",
                    value: troubleshootingManager.summary.warningCount,
                    color: .orange,
                    systemImage: "wrench.adjustable.fill"
                )

                TroubleshootStatTile(
                    title: "Healthy",
                    value: troubleshootingManager.summary.healthyCount,
                    color: .green,
                    systemImage: "checkmark.seal.fill"
                )
            }

            Text(troubleshootingManager.statusMessage)
                .font(.subheadline)
                .foregroundStyle(Color.imnextSecondaryText)
        }
        .padding()
        .background(Color.imnextCardBackground, in: RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.brandOrange.opacity(0.22), lineWidth: 1)
        }
    }

    private var homeCheckCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Home Check", systemImage: "checklist.checked")
                .font(.headline)

            Button {
                troubleshootingManager.connectOrRefresh()
            } label: {
                Label(
                    troubleshootingManager.hasRequestedAccess ? "Refresh Home" : "Connect Home",
                    systemImage: "arrow.clockwise.circle.fill"
                )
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

    private var networkScanCard: some View {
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
                Label(
                    scanner.isScanning ? "Stop Network Scan" : "Start Network Scan",
                    systemImage: scanner.isScanning ? "stop.circle.fill" : "dot.radiowaves.left.and.right"
                )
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

    @ViewBuilder
    private var diagnosticsContent: some View {
        if troubleshootingManager.reports.isEmpty {
            EmptyStateView(
                systemImage: troubleshootingManager.hasRequestedAccess ? "house.slash" : "house.badge.wifi",
                title: troubleshootingManager.hasRequestedAccess ? "No Accessories Loaded" : "Home Not Connected",
                message: troubleshootingManager.hasRequestedAccess
                    ? "Refresh after Apple Home access is available."
                    : "Connect Home to load accessories and check for No Response devices."
            )
        } else {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(HomeTroubleshootingStatus.allCases) { status in
                    let reports = troubleshootingManager.reports(for: status)

                    if !reports.isEmpty {
                        TroubleshootStatusSection(
                            status: status,
                            reports: reports,
                            networkDiscoveries: scanner.discoveries
                        )
                    }
                }
            }
        }
    }

    private var lastCheckedText: String {
        guard let lastChecked = troubleshootingManager.lastChecked else {
            return "Not checked yet"
        }

        return "Last checked \(Self.timeFormatter.string(from: lastChecked))"
    }

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter
    }()
}

private struct TroubleshootStatusSection: View {
    let status: HomeTroubleshootingStatus
    let reports: [HomeAccessoryTroubleshootingReport]
    let networkDiscoveries: [NetworkAccessoryDiscovery]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: status.systemImage)
                    .foregroundStyle(status.tint)

                Text(status.title)
                    .font(.headline)

                Text("\(reports.count)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(status.tint)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(status.tint.opacity(0.14), in: Capsule())
            }

            ForEach(reports) { report in
                TroubleshootAccessoryCard(
                    report: report,
                    networkDiscoveries: networkDiscoveries
                )
            }
        }
    }
}

private struct TroubleshootAccessoryCard: View {
    let report: HomeAccessoryTroubleshootingReport
    let networkDiscoveries: [NetworkAccessoryDiscovery]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: report.status.systemImage)
                    .font(.title3)
                    .foregroundStyle(report.status.tint)
                    .frame(width: 28)

                VStack(alignment: .leading, spacing: 4) {
                    Text(report.name)
                        .font(.headline)

                    Text(metadataLine)
                        .font(.subheadline)
                        .foregroundStyle(Color.imnextSecondaryText)
                }

                Spacer()

                Text(report.status.title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(report.status.tint)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(report.status.tint.opacity(0.14), in: Capsule())
            }

            evidenceGrid

            if !report.readings.isEmpty {
                readingsSection
            }

            if report.status != .healthy {
                TroubleshootRecommendationList(
                    title: "Likely Causes",
                    systemImage: "questionmark.circle.fill",
                    items: report.probableCauses,
                    tint: report.status.tint
                )

                TroubleshootRecommendationList(
                    title: "Next Steps",
                    systemImage: "arrow.right.circle.fill",
                    items: report.recommendedActions,
                    tint: Color.brandOrange
                )
            }

            networkComparison
        }
        .padding()
        .background(Color.imnextCardBackground, in: RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .stroke(report.status.tint.opacity(0.22), lineWidth: 1)
        }
    }

    private var metadataLine: String {
        var parts = [report.homeName, report.roomName, report.categoryName]

        if let model = report.model, !model.isEmpty {
            parts.append(model)
        }

        if let manufacturer = report.manufacturer, !manufacturer.isEmpty {
            parts.append(manufacturer)
        }

        return parts.joined(separator: " • ")
    }

    private var evidenceGrid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 8)], alignment: .leading, spacing: 8) {
            ForEach(report.evidence, id: \.self) { item in
                Label(item, systemImage: "info.circle")
                    .font(.caption)
                    .foregroundStyle(Color.imnextSecondaryText)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.imnextAccentBackground, in: RoundedRectangle(cornerRadius: 8))
            }
        }
    }

    private var readingsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Accessory Details")
                .font(.subheadline.weight(.semibold))

            ForEach(report.readings) { reading in
                HStack(alignment: .top, spacing: 10) {
                    Text(reading.title)
                        .font(.caption.weight(.semibold))

                    Spacer(minLength: 12)

                    Text(reading.errorMessage ?? reading.valueDescription)
                        .font(.caption)
                        .foregroundStyle(reading.isWarning ? Color.orange : Color.imnextSecondaryText)
                        .multilineTextAlignment(.trailing)
                }
            }
        }
        .padding(12)
        .background(Color.imnextBackground, in: RoundedRectangle(cornerRadius: 10))
    }

    @ViewBuilder
    private var networkComparison: some View {
        if report.status != .healthy {
            VStack(alignment: .leading, spacing: 8) {
                Text("Network Comparison")
                    .font(.subheadline.weight(.semibold))

                if matchingDiscoveries.isEmpty {
                    Text(networkHint)
                        .font(.caption)
                        .foregroundStyle(Color.imnextSecondaryText)
                } else {
                    ForEach(matchingDiscoveries) { discovery in
                        TroubleshootNetworkDiscoveryRow(discovery: discovery)
                    }
                }
            }
            .padding(12)
            .background(Color.imnextBackground, in: RoundedRectangle(cornerRadius: 10))
        }
    }

    private var matchingDiscoveries: [NetworkAccessoryDiscovery] {
        networkDiscoveries.filter { discovery in
            let discoveryText = normalized(
                [discovery.name, discovery.serviceName, discovery.serviceType]
                    .joined(separator: " ")
            )

            return report.networkSearchTerms.contains { term in
                let normalizedTerm = normalized(term)
                return normalizedTerm.count >= 4 && discoveryText.contains(normalizedTerm)
            }
        }
    }

    private var networkHint: String {
        if networkDiscoveries.isEmpty {
            return "Run Network Scan while connected to the home Wi-Fi."
        }

        if report.isLevelLock {
            return "No direct network service matched. Level locks often depend on a nearby Home hub, Thread, or Bluetooth path."
        }

        return "No direct local network service matched this accessory."
    }

    private func normalized(_ value: String) -> String {
        value
            .lowercased()
            .filter { $0.isLetter || $0.isNumber }
    }
}

private struct TroubleshootRecommendationList: View {
    let title: String
    let systemImage: String
    let items: [String]
    let tint: Color

    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Label(title, systemImage: systemImage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(tint)

                ForEach(items, id: \.self) { item in
                    Text(item)
                        .font(.caption)
                        .foregroundStyle(Color.imnextSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(12)
            .background(Color.imnextBackground, in: RoundedRectangle(cornerRadius: 10))
        }
    }
}

private struct TroubleshootNetworkDiscoveryRow: View {
    let discovery: NetworkAccessoryDiscovery

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(discovery.name)
                    .font(.caption.weight(.semibold))

                Spacer()

                Text(discovery.serviceName)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.brandOrange)
            }

            Text("\(discovery.serviceType) • \(discovery.interfaceName)")
                .font(.caption2)
                .foregroundStyle(Color.imnextSecondaryText)
        }
        .padding(10)
        .background(Color.imnextAccentBackground, in: RoundedRectangle(cornerRadius: 8))
    }
}

private struct TroubleshootStatTile: View {
    let title: String
    let value: Int
    let color: Color
    let systemImage: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: systemImage)
                .foregroundStyle(color)

            Text("\(value)")
                .font(.title2.bold())
                .foregroundStyle(Color.imnextPrimaryText)

            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.imnextSecondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.imnextBackground, in: RoundedRectangle(cornerRadius: 10))
    }
}

private extension HomeTroubleshootingStatus {
    var tint: Color {
        switch self {
        case .noResponse:
            return .red
        case .warning:
            return .orange
        case .healthy:
            return .green
        }
    }
}

#if DEBUG
#Preview {
    TroubleshootView(
        troubleshootingManager: .preview(
            reports: [
                .previewLevelLockNoResponse,
                .previewLockWarning,
                .previewHealthyHub
            ]
        )
    )
}
#endif
