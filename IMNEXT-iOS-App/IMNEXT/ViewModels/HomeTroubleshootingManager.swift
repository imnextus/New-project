import Foundation
import HomeKit

final class HomeTroubleshootingManager: NSObject, ObservableObject {
    @Published private(set) var reports: [HomeAccessoryTroubleshootingReport] = []
    @Published private(set) var statusMessage = "Connect Apple Home to check accessories."
    @Published private(set) var hasRequestedAccess = false
    @Published private(set) var isChecking = false
    @Published private(set) var lastChecked: Date?

    private var homeManager: HMHomeManager?
    private var activeReadRun = UUID()
    private var pendingReadCount = 0

    private let diagnosticCharacteristicTypes: Set<String> = [
        HMCharacteristicTypeBatteryLevel,
        HMCharacteristicTypeCurrentLockMechanismState,
        HMCharacteristicTypeLockMechanismLastKnownAction,
        HMCharacteristicTypeStatusLowBattery,
        HMCharacteristicTypeTargetLockMechanismState
    ]

    var summary: HomeTroubleshootingSummary {
        HomeTroubleshootingSummary(reports: reports)
    }

    func connectOrRefresh() {
        hasRequestedAccess = true
        isChecking = true
        statusMessage = "Checking Apple Home..."
        activeReadRun = UUID()
        pendingReadCount = 0

        let manager = HMHomeManager()
        manager.delegate = self
        homeManager = manager
    }

    func reports(for status: HomeTroubleshootingStatus) -> [HomeAccessoryTroubleshootingReport] {
        reports.filter { $0.status == status }
    }
}

extension HomeTroubleshootingManager: HMHomeManagerDelegate {
    func homeManagerDidUpdateHomes(_ manager: HMHomeManager) {
        DispatchQueue.main.async { [weak self] in
            self?.loadReports(from: manager)
        }
    }

    func homeManager(_ manager: HMHomeManager, didUpdate status: HMHomeManagerAuthorizationStatus) {
        DispatchQueue.main.async { [weak self] in
            if let message = self?.authorizationMessage(for: status) {
                self?.statusMessage = message
                self?.isChecking = false
            }
        }
    }
}

extension HomeTroubleshootingManager: HMAccessoryDelegate {
    func accessoryDidUpdateReachability(_ accessory: HMAccessory) {
        DispatchQueue.main.async { [weak self] in
            guard let manager = self?.homeManager else { return }
            self?.loadReports(from: manager)
        }
    }

    func accessory(
        _ accessory: HMAccessory,
        service: HMService,
        didUpdateValueFor characteristic: HMCharacteristic
    ) {
        DispatchQueue.main.async { [weak self] in
            self?.updateReport(
                for: accessory.uniqueIdentifier,
                with: HomeCharacteristicReading(characteristic: characteristic, error: nil)
            )
        }
    }
}

private extension HomeTroubleshootingManager {
    func loadReports(from manager: HMHomeManager) {
        if #available(iOS 13.0, *), let message = authorizationMessage(for: manager.authorizationStatus) {
            reports = []
            statusMessage = message
            isChecking = false
            lastChecked = Date()
            return
        }

        let homes = manager.homes.sorted {
            $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
        let accessories = homes.flatMap(\.accessories)

        reports = sortedReports(
            homes.flatMap { home in
                home.accessories.map { accessory in
                    accessory.delegate = self
                    return HomeAccessoryTroubleshootingReport(home: home, accessory: accessory)
                }
            }
        )

        guard !homes.isEmpty else {
            statusMessage = "No Apple Home homes were found."
            isChecking = false
            lastChecked = Date()
            return
        }

        guard !accessories.isEmpty else {
            statusMessage = "No accessories were found in Apple Home."
            isChecking = false
            lastChecked = Date()
            return
        }

        readDiagnosticValues(from: accessories)
    }

    func readDiagnosticValues(from accessories: [HMAccessory]) {
        let runID = UUID()
        activeReadRun = runID

        let reads = accessories.flatMap { accessory in
            diagnosticCharacteristics(in: accessory).map { characteristic in
                (accessoryID: accessory.uniqueIdentifier, characteristic: characteristic)
            }
        }

        guard !reads.isEmpty else {
            finishCurrentCheck(message: "Checked \(reports.count) accessory\(reports.count == 1 ? "" : "ies").")
            return
        }

        pendingReadCount = reads.count
        isChecking = true
        statusMessage = "Reading accessory details..."

        for read in reads {
            read.characteristic.readValue { [weak self] error in
                DispatchQueue.main.async {
                    self?.handleReadCompletion(
                        runID: runID,
                        accessoryID: read.accessoryID,
                        characteristic: read.characteristic,
                        error: error
                    )
                }
            }
        }
    }

    func diagnosticCharacteristics(in accessory: HMAccessory) -> [HMCharacteristic] {
        accessory.services
            .flatMap(\.characteristics)
            .filter { characteristic in
                diagnosticCharacteristicTypes.contains(characteristic.characteristicType)
                    && characteristic.properties.contains(HMCharacteristicPropertyReadable)
            }
            .sorted { first, second in
                readingSortOrder(for: first.characteristicType) < readingSortOrder(for: second.characteristicType)
            }
    }

    func handleReadCompletion(
        runID: UUID,
        accessoryID: UUID,
        characteristic: HMCharacteristic,
        error: Error?
    ) {
        guard runID == activeReadRun else { return }

        updateReport(
            for: accessoryID,
            with: HomeCharacteristicReading(characteristic: characteristic, error: error)
        )

        pendingReadCount -= 1

        if pendingReadCount <= 0 {
            let issueCount = summary.noResponseCount + summary.warningCount
            let issueText = issueCount == 0
                ? "No issues found."
                : "\(issueCount) accessory issue\(issueCount == 1 ? "" : "s") found."
            finishCurrentCheck(message: issueText)
        }
    }

    func updateReport(for accessoryID: UUID, with reading: HomeCharacteristicReading) {
        var updatedReports = reports

        guard let index = updatedReports.firstIndex(where: { $0.id == accessoryID }) else {
            return
        }

        updatedReports[index].upsert(reading)
        reports = sortedReports(updatedReports)
    }

    func finishCurrentCheck(message: String) {
        statusMessage = message
        isChecking = false
        lastChecked = Date()
    }

    func authorizationMessage(for status: HMHomeManagerAuthorizationStatus) -> String? {
        if status.contains(.restricted) {
            return "Apple Home access is restricted on this device."
        }

        if !status.contains(.authorized) {
            return "Apple Home access is not authorized. Allow Home access in Settings, then refresh."
        }

        return nil
    }

    func sortedReports(_ reports: [HomeAccessoryTroubleshootingReport]) -> [HomeAccessoryTroubleshootingReport] {
        reports.sorted {
            if $0.status.sortOrder != $1.status.sortOrder {
                return $0.status.sortOrder < $1.status.sortOrder
            }

            return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
    }

    func readingSortOrder(for characteristicType: String) -> Int {
        switch characteristicType {
        case HMCharacteristicTypeStatusLowBattery:
            return 0
        case HMCharacteristicTypeBatteryLevel:
            return 1
        case HMCharacteristicTypeCurrentLockMechanismState:
            return 2
        case HMCharacteristicTypeTargetLockMechanismState:
            return 3
        case HMCharacteristicTypeLockMechanismLastKnownAction:
            return 4
        default:
            return 10
        }
    }
}

struct HomeTroubleshootingSummary {
    let totalCount: Int
    let healthyCount: Int
    let warningCount: Int
    let noResponseCount: Int

    init(reports: [HomeAccessoryTroubleshootingReport]) {
        totalCount = reports.count
        healthyCount = reports.filter { $0.status == .healthy }.count
        warningCount = reports.filter { $0.status == .warning }.count
        noResponseCount = reports.filter { $0.status == .noResponse }.count
    }
}

enum HomeTroubleshootingStatus: String, CaseIterable, Identifiable {
    case noResponse
    case warning
    case healthy

    var id: String { rawValue }

    var title: String {
        switch self {
        case .noResponse:
            return "No Response"
        case .warning:
            return "Needs Review"
        case .healthy:
            return "Healthy"
        }
    }

    var systemImage: String {
        switch self {
        case .noResponse:
            return "exclamationmark.triangle.fill"
        case .warning:
            return "wrench.adjustable.fill"
        case .healthy:
            return "checkmark.seal.fill"
        }
    }

    var sortOrder: Int {
        switch self {
        case .noResponse:
            return 0
        case .warning:
            return 1
        case .healthy:
            return 2
        }
    }
}

struct HomeAccessoryTroubleshootingReport: Identifiable, Hashable {
    let id: UUID
    let name: String
    let homeName: String
    let roomName: String
    let categoryName: String
    let model: String?
    let manufacturer: String?
    let firmwareVersion: String?
    let isReachable: Bool
    let isBlocked: Bool
    let isBridged: Bool
    let bridgedAccessoryCount: Int
    let isLock: Bool
    let isLevelLock: Bool
    var readings: [HomeCharacteristicReading] = []
    var lastUpdated = Date()

    init(home: HMHome, accessory: HMAccessory) {
        id = accessory.uniqueIdentifier
        name = accessory.name
        homeName = home.name
        roomName = accessory.room?.name ?? "No Room"
        categoryName = accessory.category.localizedDescription
        model = accessory.model
        manufacturer = accessory.manufacturer
        firmwareVersion = accessory.firmwareVersion
        isReachable = accessory.isReachable
        isBlocked = accessory.isBlocked
        isBridged = accessory.isBridged

        let bridgeIdentifierCount = accessory.uniqueIdentifiersForBridgedAccessories?.count ?? 0
        bridgedAccessoryCount = max(accessory.bridgedAccessories.count, bridgeIdentifierCount)

        let hasLockService = accessory.services.contains { service in
            service.serviceType == HMServiceTypeLockMechanism
                || service.serviceType == HMServiceTypeLockManagement
        }
        let looksLikeLock = accessory.name.localizedCaseInsensitiveContains("lock")
            || accessory.category.categoryType == HMAccessoryCategoryTypeDoorLock
        isLock = hasLockService || looksLikeLock

        let identity = [accessory.name, accessory.model ?? "", accessory.manufacturer ?? ""]
            .joined(separator: " ")
        isLevelLock = identity.localizedCaseInsensitiveContains("level")
    }

    init(
        id: UUID = UUID(),
        name: String,
        homeName: String,
        roomName: String,
        categoryName: String,
        model: String? = nil,
        manufacturer: String? = nil,
        firmwareVersion: String? = nil,
        isReachable: Bool,
        isBlocked: Bool = false,
        isBridged: Bool = false,
        bridgedAccessoryCount: Int = 0,
        isLock: Bool = false,
        isLevelLock: Bool = false,
        readings: [HomeCharacteristicReading] = []
    ) {
        self.id = id
        self.name = name
        self.homeName = homeName
        self.roomName = roomName
        self.categoryName = categoryName
        self.model = model
        self.manufacturer = manufacturer
        self.firmwareVersion = firmwareVersion
        self.isReachable = isReachable
        self.isBlocked = isBlocked
        self.isBridged = isBridged
        self.bridgedAccessoryCount = bridgedAccessoryCount
        self.isLock = isLock
        self.isLevelLock = isLevelLock
        self.readings = readings
    }

    var status: HomeTroubleshootingStatus {
        if !isReachable {
            return .noResponse
        }

        if isBlocked || readings.contains(where: { $0.isWarning }) {
            return .warning
        }

        return .healthy
    }

    var evidence: [String] {
        var items: [String] = []

        items.append(isReachable ? "Reachable in Apple Home" : "No Response in Apple Home")

        if isBlocked {
            items.append("Accessory is blocked")
        }

        if isBridged {
            items.append("Behind a bridge")
        } else if bridgedAccessoryCount > 0 {
            items.append("Bridge for \(bridgedAccessoryCount) accessory\(bridgedAccessoryCount == 1 ? "" : "ies")")
        }

        if let firmwareVersion, !firmwareVersion.isEmpty {
            items.append("Firmware \(firmwareVersion)")
        }

        return items
    }

    var probableCauses: [String] {
        if !isReachable {
            if isLevelLock {
                return [
                    "The Level Lock may be outside stable Bluetooth or Thread range of the active Home hub.",
                    "The lock battery may be weak even if the lock still works manually.",
                    "The Home hub or bridge may be offline, updating, or on the wrong network.",
                    "The lock firmware may need an update in the Level app."
                ]
            }

            if isLock {
                return [
                    "The lock may be out of range of the nearest Home hub.",
                    "The lock battery may be low or temporarily unable to wake.",
                    "The Home hub may be offline or not close enough for reliable control."
                ]
            }

            if isBridged {
                return [
                    "The bridge may be offline or disconnected from the home network.",
                    "The accessory may be out of range of its bridge.",
                    "The bridge firmware may need an update."
                ]
            }

            return [
                "The accessory may be offline or out of range.",
                "The Home hub may be unavailable.",
                "The iPhone may not be on the same local network as the home."
            ]
        }

        var causes: [String] = []

        if isBlocked {
            causes.append("HomeKit has blocked this accessory from normal control.")
        }

        for reading in readings where reading.isWarning {
            if let errorMessage = reading.errorMessage {
                causes.append("\(reading.title) could not be read: \(errorMessage)")
            } else {
                causes.append("\(reading.title) reports \(reading.valueDescription).")
            }
        }

        return causes
    }

    var recommendedActions: [String] {
        if !isReachable {
            if isLevelLock {
                return [
                    "Replace or test the Level Lock battery first.",
                    "Move a HomePod or Apple TV closer to the door and wait a few minutes.",
                    "Open the Level app and check firmware, calibration, and connection status.",
                    "Restart the Home hub and confirm the iPhone is on the correct Wi-Fi."
                ]
            }

            if isLock {
                return [
                    "Check the lock battery and wake the lock manually.",
                    "Move the Home hub closer to the lock.",
                    "Restart the Home hub, then refresh this screen."
                ]
            }

            if isBridged {
                return [
                    "Power-cycle the bridge.",
                    "Confirm the bridge is connected to the same network.",
                    "Refresh this screen after the bridge comes back online."
                ]
            }

            return [
                "Confirm the accessory has power.",
                "Restart the Home hub or accessory.",
                "Run Network Scan while connected to the home Wi-Fi."
            ]
        }

        if isBlocked {
            return [
                "Remove and re-add the accessory only after checking the vendor app.",
                "Confirm the accessory firmware is current."
            ]
        }

        if readings.contains(where: { $0.isWarning }) {
            return [
                "Fix the warning shown above, then refresh this scan.",
                "Check the vendor app for firmware or battery details."
            ]
        }

        return []
    }

    var networkSearchTerms: [String] {
        [name, model ?? "", manufacturer ?? ""]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    mutating func upsert(_ reading: HomeCharacteristicReading) {
        if let index = readings.firstIndex(where: { $0.id == reading.id }) {
            readings[index] = reading
        } else {
            readings.append(reading)
        }

        readings.sort { $0.sortOrder < $1.sortOrder }
        lastUpdated = Date()
    }
}

struct HomeCharacteristicReading: Identifiable, Hashable {
    let id: String
    let title: String
    let valueDescription: String
    let errorMessage: String?
    let isWarning: Bool
    let sortOrder: Int

    init(characteristic: HMCharacteristic, error: Error?) {
        id = characteristic.uniqueIdentifier.uuidString
        title = Self.title(for: characteristic)
        valueDescription = Self.valueDescription(for: characteristic)
        errorMessage = error.map(Self.errorDescription)
        isWarning = error != nil || Self.isWarningValue(characteristic)
        sortOrder = Self.sortOrder(for: characteristic.characteristicType)
    }

    init(
        id: String = UUID().uuidString,
        title: String,
        valueDescription: String,
        errorMessage: String? = nil,
        isWarning: Bool = false,
        sortOrder: Int = 10
    ) {
        self.id = id
        self.title = title
        self.valueDescription = valueDescription
        self.errorMessage = errorMessage
        self.isWarning = isWarning
        self.sortOrder = sortOrder
    }
}

private extension HomeCharacteristicReading {
    static func title(for characteristic: HMCharacteristic) -> String {
        switch characteristic.characteristicType {
        case HMCharacteristicTypeBatteryLevel:
            return "Battery"
        case HMCharacteristicTypeCurrentLockMechanismState:
            return "Lock state"
        case HMCharacteristicTypeLockMechanismLastKnownAction:
            return "Last lock action"
        case HMCharacteristicTypeStatusLowBattery:
            return "Low battery"
        case HMCharacteristicTypeTargetLockMechanismState:
            return "Target lock state"
        default:
            return characteristic.localizedDescription
        }
    }

    static func valueDescription(for characteristic: HMCharacteristic) -> String {
        switch characteristic.characteristicType {
        case HMCharacteristicTypeBatteryLevel:
            guard let value = numberValue(from: characteristic.value) else { return "Unknown" }
            return "\(value)%"
        case HMCharacteristicTypeCurrentLockMechanismState:
            return currentLockStateDescription(from: characteristic.value)
        case HMCharacteristicTypeLockMechanismLastKnownAction:
            return lastLockActionDescription(from: characteristic.value)
        case HMCharacteristicTypeStatusLowBattery:
            return lowBatteryDescription(from: characteristic.value)
        case HMCharacteristicTypeTargetLockMechanismState:
            return targetLockStateDescription(from: characteristic.value)
        default:
            return characteristic.value.map { "\($0)" } ?? "Unknown"
        }
    }

    static func isWarningValue(_ characteristic: HMCharacteristic) -> Bool {
        switch characteristic.characteristicType {
        case HMCharacteristicTypeBatteryLevel:
            guard let value = numberValue(from: characteristic.value) else { return false }
            return value <= 20
        case HMCharacteristicTypeCurrentLockMechanismState:
            guard let value = numberValue(from: characteristic.value) else { return false }
            return value == 2 || value == 3
        case HMCharacteristicTypeStatusLowBattery:
            return numberValue(from: characteristic.value) == 1
        default:
            return false
        }
    }

    static func sortOrder(for characteristicType: String) -> Int {
        switch characteristicType {
        case HMCharacteristicTypeStatusLowBattery:
            return 0
        case HMCharacteristicTypeBatteryLevel:
            return 1
        case HMCharacteristicTypeCurrentLockMechanismState:
            return 2
        case HMCharacteristicTypeTargetLockMechanismState:
            return 3
        case HMCharacteristicTypeLockMechanismLastKnownAction:
            return 4
        default:
            return 10
        }
    }

    static func numberValue(from value: Any?) -> Int? {
        if let number = value as? NSNumber {
            return number.intValue
        }

        return value as? Int
    }

    static func lowBatteryDescription(from value: Any?) -> String {
        switch numberValue(from: value) {
        case 0:
            return "Normal"
        case 1:
            return "Low"
        default:
            return "Unknown"
        }
    }

    static func currentLockStateDescription(from value: Any?) -> String {
        switch numberValue(from: value) {
        case 0:
            return "Unlocked"
        case 1:
            return "Locked"
        case 2:
            return "Jammed"
        case 3:
            return "Unknown"
        default:
            return "Unknown"
        }
    }

    static func targetLockStateDescription(from value: Any?) -> String {
        switch numberValue(from: value) {
        case 0:
            return "Unlock requested"
        case 1:
            return "Lock requested"
        default:
            return "Unknown"
        }
    }

    static func lastLockActionDescription(from value: Any?) -> String {
        switch numberValue(from: value) {
        case 0:
            return "Locked from inside"
        case 1:
            return "Unlocked from inside"
        case 2:
            return "Locked from outside"
        case 3:
            return "Unlocked from outside"
        case 4:
            return "Locked with keypad"
        case 5:
            return "Unlocked with keypad"
        case 6:
            return "Locked remotely"
        case 7:
            return "Unlocked remotely"
        case 8:
            return "Auto-locked"
        case 9:
            return "Locked manually"
        case 10:
            return "Unlocked manually"
        default:
            return "Unknown"
        }
    }

    static func errorDescription(_ error: Error) -> String {
        let nsError = error as NSError
        return "\(nsError.localizedDescription) (HomeKit code \(nsError.code))"
    }
}

extension HomeTroubleshootingManager {
    static func preview(reports: [HomeAccessoryTroubleshootingReport]) -> HomeTroubleshootingManager {
        let manager = HomeTroubleshootingManager()
        manager.hasRequestedAccess = true
        manager.reports = reports
        manager.lastChecked = Date()
        manager.statusMessage = "Preview diagnostics loaded."
        return manager
    }
}

extension HomeAccessoryTroubleshootingReport {
    static let previewLevelLockNoResponse = HomeAccessoryTroubleshootingReport(
        name: "Level Lock",
        homeName: "Jonathan Home",
        roomName: "Front Door",
        categoryName: "Door Lock",
        model: "Level Lock+",
        manufacturer: "Level",
        firmwareVersion: "2.5.1",
        isReachable: false,
        isLock: true,
        isLevelLock: true
    )

    static let previewLockWarning = HomeAccessoryTroubleshootingReport(
        name: "Back Door Lock",
        homeName: "Jonathan Home",
        roomName: "Kitchen",
        categoryName: "Door Lock",
        model: "Smart Lock",
        manufacturer: "Demo",
        firmwareVersion: "1.3.0",
        isReachable: true,
        isLock: true,
        readings: [
            HomeCharacteristicReading(
                title: "Low battery",
                valueDescription: "Low",
                isWarning: true,
                sortOrder: 0
            ),
            HomeCharacteristicReading(
                title: "Lock state",
                valueDescription: "Locked",
                sortOrder: 2
            )
        ]
    )

    static let previewHealthyHub = HomeAccessoryTroubleshootingReport(
        name: "Living Room Hub",
        homeName: "Jonathan Home",
        roomName: "Living Room",
        categoryName: "Bridge",
        model: "Home Hub",
        manufacturer: "Demo",
        firmwareVersion: "4.2.0",
        isReachable: true,
        bridgedAccessoryCount: 4
    )
}
