import Foundation
import HomeKit
import NetworkExtension
import Security

final class HomeKitSetupManager: NSObject, ObservableObject {
    @Published private(set) var homes: [HMHome] = []
    @Published private(set) var statusMessage = "HomeKit is ready to connect."
    @Published private(set) var handoffStatusMessage = "Handoff removes the saved Wi-Fi package and opens Home member permissions."
    @Published private(set) var hasRequestedAccess = false

    private var homeManager: HMHomeManager?

    func requestAccess() {
        hasRequestedAccess = true
        statusMessage = "Checking HomeKit homes..."

        let manager = HMHomeManager()
        manager.delegate = self
        homeManager = manager
    }

    func startHandoff(for home: HMHome, wifiManager: HomeWiFiCredentialManager) {
        wifiManager.forgetSavedCredentials()
        handoffStatusMessage = "Secure Wi-Fi package cleared. Remove the business Apple Account from \(home.name) in the Home permissions screen."

        home.manageUsers { [weak self] error in
            DispatchQueue.main.async {
                if let error {
                    self?.handoffStatusMessage = "Home permissions could not open: \(error.localizedDescription)"
                } else {
                    self?.handoffStatusMessage = "Handoff reviewed for \(home.name). Confirm the business Apple Account is no longer listed under People."
                }
            }
        }
    }
}

extension HomeKitSetupManager: HMHomeManagerDelegate {
    func homeManagerDidUpdateHomes(_ manager: HMHomeManager) {
        homes = manager.homes.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }

        if homes.isEmpty {
            statusMessage = "No HomeKit homes found. Add a home in the Home app, then return here."
        } else {
            statusMessage = "\(homes.count) HomeKit home\(homes.count == 1 ? "" : "s") available."
        }
    }
}

final class HomeWiFiCredentialManager: ObservableObject {
    @Published private(set) var savedNetworkName = ""
    @Published private(set) var statusMessage = "No secure Wi-Fi package saved."
    @Published private(set) var isConnecting = false

    private let keychainStore: HomeWiFiKeychainStore

    init(keychainStore: HomeWiFiKeychainStore = HomeWiFiKeychainStore()) {
        self.keychainStore = keychainStore
        refreshSavedNetwork()
    }

    var hasSavedCredentials: Bool {
        !savedNetworkName.isEmpty
    }

    func saveAndConnect(networkName: String, password: String) {
        let cleanNetworkName = networkName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPassword = password.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleanNetworkName.isEmpty, !cleanPassword.isEmpty else {
            statusMessage = "Ask the client to enter both the network name and password."
            return
        }

        do {
            try keychainStore.save(HomeWiFiCredentials(networkName: cleanNetworkName, password: cleanPassword))
            savedNetworkName = cleanNetworkName
            statusMessage = "Secure package saved for \(cleanNetworkName)."
            connectToSavedNetwork()
        } catch {
            statusMessage = "Wi-Fi package could not be saved: \(error.localizedDescription)"
        }
    }

    func connectToSavedNetwork() {
        guard !isConnecting else {
            return
        }

        let credentials: HomeWiFiCredentials

        do {
            credentials = try keychainStore.load()
        } catch {
            statusMessage = "No saved Wi-Fi package is available."
            refreshSavedNetwork()
            return
        }

        isConnecting = true
        statusMessage = "Requesting permission to join \(credentials.networkName)..."

        let configuration = NEHotspotConfiguration(
            ssid: credentials.networkName,
            passphrase: credentials.password,
            isWEP: false
        )
        configuration.joinOnce = false

        NEHotspotConfigurationManager.shared.apply(configuration) { [weak self] error in
            DispatchQueue.main.async {
                guard let self else {
                    return
                }

                self.isConnecting = false

                if let error = error as NSError? {
                    if error.domain == NEHotspotConfigurationErrorDomain,
                       error.code == NEHotspotConfigurationError.alreadyAssociated.rawValue {
                        self.statusMessage = "Already connected to \(credentials.networkName)."
                    } else {
                        self.statusMessage = "Wi-Fi join failed: \(error.localizedDescription)"
                    }
                } else {
                    self.statusMessage = "Connected to \(credentials.networkName)."
                }
            }
        }
    }

    func forgetSavedCredentials() {
        let networkToForget = savedNetworkName
        keychainStore.delete()

        if !networkToForget.isEmpty {
            NEHotspotConfigurationManager.shared.removeConfiguration(forSSID: networkToForget)
        }

        savedNetworkName = ""
        statusMessage = "Secure Wi-Fi package cleared."
    }

    private func refreshSavedNetwork() {
        guard let credentials = try? keychainStore.load() else {
            savedNetworkName = ""
            statusMessage = "No secure Wi-Fi package saved."
            return
        }

        savedNetworkName = credentials.networkName
        statusMessage = "Secure package ready for \(credentials.networkName)."
    }
}

struct HomeWiFiCredentials: Codable {
    let networkName: String
    let password: String
}

struct HomeWiFiKeychainStore {
    private let service = "com.jonathanosuna.IMNEXT.home-wifi-package"
    private let account = "client-home-wifi"

    func save(_ credentials: HomeWiFiCredentials) throws {
        let data = try JSONEncoder().encode(credentials)
        delete()

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
            kSecValueData as String: data
        ]

        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw HomeWiFiKeychainError.unhandledStatus(status)
        }
    }

    func load() throws -> HomeWiFiCredentials {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)

        guard status != errSecItemNotFound else {
            throw HomeWiFiKeychainError.missingCredentials
        }

        guard status == errSecSuccess else {
            throw HomeWiFiKeychainError.unhandledStatus(status)
        }

        guard let data = item as? Data else {
            throw HomeWiFiKeychainError.invalidData
        }

        return try JSONDecoder().decode(HomeWiFiCredentials.self, from: data)
    }

    func delete() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        SecItemDelete(query as CFDictionary)
    }
}

enum HomeWiFiKeychainError: LocalizedError {
    case missingCredentials
    case invalidData
    case unhandledStatus(OSStatus)

    var errorDescription: String? {
        switch self {
        case .missingCredentials:
            return "No saved credentials were found."
        case .invalidData:
            return "Saved credentials are unreadable."
        case .unhandledStatus(let status):
            return "Keychain returned status \(status)."
        }
    }
}
