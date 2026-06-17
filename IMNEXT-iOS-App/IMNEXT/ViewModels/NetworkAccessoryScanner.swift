import Foundation
import Network

final class NetworkAccessoryScanner: ObservableObject {
    @Published private(set) var discoveries: [NetworkAccessoryDiscovery] = []
    @Published private(set) var isScanning = false
    @Published private(set) var statusMessage = "Ready to scan the current Wi-Fi network."

    private var browsers: [NWBrowser] = []
    private var discoveriesByService: [SmartHomeBonjourService: [NetworkAccessoryDiscovery]] = [:]
    private let scannerQueue = DispatchQueue(label: "com.imnext.network-accessory-scanner")

    func startScan() {
        cancelBrowsers()

        discoveries = []
        discoveriesByService = [:]
        isScanning = true
        statusMessage = "Scanning for smart home accessories..."

        for service in SmartHomeBonjourService.allCases {
            startBrowser(for: service)
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self] in
            self?.finishScanIfNeeded()
        }
    }

    func stopScan() {
        cancelBrowsers()
        statusMessage = discoveries.isEmpty
            ? "Scan stopped."
            : "Scan stopped. \(discoveries.count) network service\(discoveries.count == 1 ? "" : "s") found."
    }

    private func cancelBrowsers() {
        for browser in browsers {
            browser.cancel()
        }

        browsers.removeAll()
        isScanning = false
    }

    private func startBrowser(for service: SmartHomeBonjourService) {
        let parameters = NWParameters()
        parameters.includePeerToPeer = true

        let browser = NWBrowser(
            for: .bonjour(type: service.rawValue, domain: nil),
            using: parameters
        )

        browser.browseResultsChangedHandler = { [weak self] results, _ in
            let discoveries = results.compactMap { NetworkAccessoryDiscovery(result: $0, service: service) }

            DispatchQueue.main.async {
                self?.updateDiscoveries(discoveries, for: service)
            }
        }

        browser.stateUpdateHandler = { [weak self] state in
            if case .failed(let error) = state {
                DispatchQueue.main.async {
                    self?.statusMessage = "Scan failed for \(service.displayName): \(error.localizedDescription)"
                }
            }
        }

        browser.start(queue: scannerQueue)
        browsers.append(browser)
    }

    private func updateDiscoveries(_ newDiscoveries: [NetworkAccessoryDiscovery], for service: SmartHomeBonjourService) {
        discoveriesByService[service] = newDiscoveries
        discoveries = discoveriesByService
            .values
            .flatMap { $0 }
            .sorted {
                if $0.serviceName == $1.serviceName {
                    return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
                }

                return $0.serviceName.localizedCaseInsensitiveCompare($1.serviceName) == .orderedAscending
            }

        if isScanning {
            statusMessage = discoveries.isEmpty ? "Scanning..." : "\(discoveries.count) network service\(discoveries.count == 1 ? "" : "s") found."
        }
    }

    private func finishScanIfNeeded() {
        guard isScanning else { return }

        cancelBrowsers()
        statusMessage = discoveries.isEmpty
            ? "No smart home accessories were discovered on this network."
            : "Scan complete. \(discoveries.count) network service\(discoveries.count == 1 ? "" : "s") found."
    }
}

struct NetworkAccessoryDiscovery: Identifiable, Hashable {
    let id: String
    let name: String
    let serviceName: String
    let serviceType: String
    let domain: String
    let interfaceName: String

    init?(result: NWBrowser.Result, service: SmartHomeBonjourService) {
        guard case let .service(name, type, domain, interface) = result.endpoint else {
            return nil
        }

        self.name = name
        self.serviceName = service.displayName
        self.serviceType = type
        self.domain = domain
        self.interfaceName = interface?.name ?? "Local Network"
        self.id = "\(name)-\(type)-\(domain)-\(interface?.name ?? "network")"
    }
}

enum SmartHomeBonjourService: String, CaseIterable, Identifiable {
    case homeKit = "_hap._tcp"
    case matter = "_matter._tcp"
    case matterCommissioning = "_matterc._udp"
    case googleCast = "_googlecast._tcp"
    case airPlay = "_airplay._tcp"
    case remoteAudio = "_raop._tcp"
    case espHome = "_esphomelib._tcp"
    case homeAssistant = "_home-assistant._tcp"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .homeKit:
            return "HomeKit"
        case .matter:
            return "Matter"
        case .matterCommissioning:
            return "Matter Setup"
        case .googleCast:
            return "Google Cast"
        case .airPlay:
            return "AirPlay"
        case .remoteAudio:
            return "AirPlay Audio"
        case .espHome:
            return "ESPHome"
        case .homeAssistant:
            return "Home Assistant"
        }
    }
}
