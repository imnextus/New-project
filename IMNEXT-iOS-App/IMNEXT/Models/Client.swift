import Foundation
import SwiftData

@Model
final class Client {
    var name: String
    var notes: String
    var installAddress: String
    var buildingName: String = ""
    var floor: String = ""
    var customerPhone: String = ""
    var customerEmail: String = ""
    var serviceType: String = ServiceRequestType.newInstall.rawValue
    var requestStatus: String = ServiceRequestStatus.newRequest.rawValue
    var serviceRequestSummary: String = ""
    var appointmentWindow: String = ""
    var accessNotes: String = ""
    var wifiNetworkName: String = ""
    var routerModel: String = ""
    var requestedDevices: String = ""
    var prepNotes: String = ""
    var supportNotes: String = ""
    var handoffNotes: String = ""
    var installNotes: String = ""
    var createdAt: Date = Date.now
    @Relationship(deleteRule: .cascade, inverse: \SmartHomeDevice.client)
    var devices: [SmartHomeDevice] = []

    init(
        name: String,
        notes: String = "",
        installAddress: String = "",
        buildingName: String = "",
        floor: String = "",
        customerPhone: String = "",
        customerEmail: String = "",
        serviceType: String = ServiceRequestType.newInstall.rawValue,
        requestStatus: String = ServiceRequestStatus.newRequest.rawValue,
        serviceRequestSummary: String = "",
        appointmentWindow: String = "",
        accessNotes: String = "",
        wifiNetworkName: String = "",
        routerModel: String = "",
        requestedDevices: String = "",
        prepNotes: String = "",
        supportNotes: String = "",
        handoffNotes: String = "",
        installNotes: String = "",
        devices: [SmartHomeDevice] = [],
        createdAt: Date = .now
    ) {
        self.name = name
        self.notes = notes
        self.installAddress = installAddress
        self.buildingName = buildingName
        self.floor = floor
        self.customerPhone = customerPhone
        self.customerEmail = customerEmail
        self.serviceType = serviceType
        self.requestStatus = requestStatus
        self.serviceRequestSummary = serviceRequestSummary
        self.appointmentWindow = appointmentWindow
        self.accessNotes = accessNotes
        self.wifiNetworkName = wifiNetworkName
        self.routerModel = routerModel
        self.requestedDevices = requestedDevices
        self.prepNotes = prepNotes
        self.supportNotes = supportNotes
        self.handoffNotes = handoffNotes
        self.installNotes = installNotes
        self.devices = devices
        self.createdAt = createdAt
    }
}

extension Client {
    static let pacificGateBuildingName = "Pacific Gate"

    static var jonathanOsunaDemoClient: Client {
        Client(
            name: "Jonathan Osuna",
            notes: "Personal demo setup for showing clients a complete smart home example.",
            installAddress: "3947 Alabama St San Diego, CA 92104",
            buildingName: "Home",
            customerPhone: "(619) 555-0188",
            customerEmail: "jonathan@example.com",
            serviceType: ServiceRequestType.supportVisit.rawValue,
            requestStatus: ServiceRequestStatus.booked.rawValue,
            serviceRequestSummary: "Validate the current HomeKit setup and document a clean client handoff.",
            appointmentWindow: "Today, 2:00 PM - 4:00 PM",
            accessNotes: "Installer has direct access for demo testing.",
            wifiNetworkName: "Home Network",
            routerModel: "Primary router",
            requestedDevices: "Review existing cameras, lock, hub, and motion sensor.",
            prepNotes: "Run network scan before changing any device names.",
            supportNotes: "Confirm live view, motion alerts, and Home app room names.",
            handoffNotes: "Use this profile as the finished-work example for client walkthroughs.",
            installNotes: "Use this profile with Test Install to scan the current network and demonstrate an existing setup."
        )
    }

    static let legacyPacificGateClientNames = [
        "Harbor View Lofts",
        "Gaslamp Smart Condo",
        "East Village Townhome",
        "Little Italy Residence",
        "Columbia District Suite",
        "Marina District Loft",
        "Core District Apartment",
        "Cortez Hill Home",
        "Ballpark District Condo",
        "Seaport Village Studio"
    ]

    static var pacificGateClients: [Client] {
        [
            Client(
                name: "Olivia Martinez",
                notes: "Pacific Gate resident for testing floor tabs.",
                installAddress: "Pacific Gate, Floor 9, Downtown San Diego, CA 92101",
                buildingName: pacificGateBuildingName,
                floor: "Floor 9",
                customerPhone: "(619) 555-0101",
                customerEmail: "olivia@example.com",
                serviceType: ServiceRequestType.newInstall.rawValue,
                requestStatus: ServiceRequestStatus.readyToBook.rawValue,
                serviceRequestSummary: "Install a front door camera, living room hub, and entry sensor.",
                appointmentWindow: "Ready for weekday afternoon booking",
                accessNotes: "Confirm concierge access and elevator reservation before arrival.",
                wifiNetworkName: "HarborView-Test",
                routerModel: "Eero Pro 6E",
                requestedDevices: "Door camera, hub, entry sensor",
                prepNotes: "Bring adhesive mounts and one extra contact sensor.",
                supportNotes: "Client wants a simple Home app walkthrough after install.",
                installNotes: "Pacific Gate apartment install near the waterfront."
            ),
            Client(
                name: "Ethan Brooks",
                notes: "Pacific Gate resident for smart home setup testing.",
                installAddress: "Pacific Gate, Floor 9, Downtown San Diego, CA 92101",
                buildingName: pacificGateBuildingName,
                floor: "Floor 9",
                customerPhone: "(619) 555-0102",
                customerEmail: "ethan@example.com",
                serviceType: ServiceRequestType.consultation.rawValue,
                requestStatus: ServiceRequestStatus.newRequest.rawValue,
                serviceRequestSummary: "Quote a condo starter setup with camera coverage and HomeKit room planning.",
                appointmentWindow: "Needs first-call scheduling",
                accessNotes: "Ask about parking and building access during intake.",
                wifiNetworkName: "Gaslamp-Condo-Test",
                routerModel: "Google Nest Wifi Pro",
                requestedDevices: "Camera options, smart lock compatibility, hub recommendation",
                prepNotes: "Confirm whether the client owns HomeKit-compatible hardware.",
                installNotes: "Condo install with living room and entryway coverage."
            ),
            Client(
                name: "Sophia Nguyen",
                notes: "Pacific Gate resident for smart home setup testing.",
                installAddress: "Pacific Gate, Floor 14, Downtown San Diego, CA 92101",
                buildingName: pacificGateBuildingName,
                floor: "Floor 14",
                customerPhone: "(619) 555-0103",
                customerEmail: "sophia@example.com",
                serviceType: ServiceRequestType.newInstall.rawValue,
                requestStatus: ServiceRequestStatus.booked.rawValue,
                serviceRequestSummary: "Install multi-zone HomeKit devices and verify Wi-Fi coverage.",
                appointmentWindow: "Friday, 10:00 AM - 1:00 PM",
                accessNotes: "Client will meet installer in lobby.",
                wifiNetworkName: "EastVillage-Test",
                routerModel: "Netgear Orbi 750",
                requestedDevices: "Two cameras, door lock, motion sensor, hub",
                prepNotes: "Charge drill batteries and pack wall anchors.",
                installNotes: "Condo install with multiple zones."
            ),
            Client(
                name: "Marcus Johnson",
                notes: "Pacific Gate resident located downtown.",
                installAddress: "Pacific Gate, Floor 14, Downtown San Diego, CA 92101",
                buildingName: pacificGateBuildingName,
                floor: "Floor 14",
                customerPhone: "(619) 555-0104",
                customerEmail: "marcus@example.com",
                serviceType: ServiceRequestType.troubleshooting.rawValue,
                requestStatus: ServiceRequestStatus.supportFollowUp.rawValue,
                serviceRequestSummary: "Resolve intermittent front door camera alerts and review balcony coverage.",
                appointmentWindow: "Follow up after network scan",
                accessNotes: "Ask client to keep router cabinet unlocked.",
                wifiNetworkName: "LittleItaly-Test",
                routerModel: "Eero 6+",
                requestedDevices: "Front door camera, balcony sensor",
                supportNotes: "Check HomeKit No Response reports before recommending hardware changes.",
                installNotes: "Apartment install focused on front door and balcony."
            ),
            Client(
                name: "Ava Patel",
                notes: "Pacific Gate resident for install workflow testing.",
                installAddress: "Pacific Gate, Floor 21, Downtown San Diego, CA 92101",
                buildingName: pacificGateBuildingName,
                floor: "Floor 21",
                customerPhone: "(619) 555-0105",
                customerEmail: "ava@example.com",
                serviceType: ServiceRequestType.upgrade.rawValue,
                requestStatus: ServiceRequestStatus.prepNeeded.rawValue,
                serviceRequestSummary: "Upgrade an existing setup with better bedroom and living room coverage.",
                appointmentWindow: "Saturday morning preferred",
                accessNotes: "Confirm visitor parking instructions.",
                wifiNetworkName: "ColumbiaSuite-Test",
                routerModel: "TP-Link Deco XE75",
                requestedDevices: "Bedroom sensor, living room camera, hub check",
                prepNotes: "Review existing accessory names before arrival.",
                installNotes: "Install with living room and bedroom coverage."
            ),
            Client(
                name: "Noah Kim",
                notes: "Pacific Gate resident in a downtown residence.",
                installAddress: "Pacific Gate, Floor 21, Downtown San Diego, CA 92101",
                buildingName: pacificGateBuildingName,
                floor: "Floor 21",
                customerPhone: "(619) 555-0106",
                customerEmail: "noah@example.com",
                serviceType: ServiceRequestType.newInstall.rawValue,
                requestStatus: ServiceRequestStatus.readyToBook.rawValue,
                serviceRequestSummary: "Plan HomeKit coverage for an open loft floor plan.",
                appointmentWindow: "Ready for evening booking",
                accessNotes: "Ask about loading dock access if ladder is needed.",
                wifiNetworkName: "MarinaLoft-Test",
                routerModel: "AmpliFi Alien",
                requestedDevices: "Loft camera, smart plug, hub recommendation",
                prepNotes: "Use floor plan view to mark device placement options.",
                installNotes: "Loft install with open floor plan."
            ),
            Client(
                name: "Mia Thompson",
                notes: "Pacific Gate resident for general client workflow testing.",
                installAddress: "Pacific Gate, Floor 32, Downtown San Diego, CA 92101",
                buildingName: pacificGateBuildingName,
                floor: "Floor 32",
                customerPhone: "(619) 555-0107",
                customerEmail: "mia@example.com",
                serviceType: ServiceRequestType.consultation.rawValue,
                requestStatus: ServiceRequestStatus.newRequest.rawValue,
                serviceRequestSummary: "Collect requirements for an apartment HomeKit starter package.",
                appointmentWindow: "Needs discovery call",
                accessNotes: "Confirm preferred contact method.",
                wifiNetworkName: "CoreApt-Test",
                routerModel: "Linksys Velop",
                requestedDevices: "Starter package options",
                installNotes: "Apartment install in Pacific Gate."
            ),
            Client(
                name: "Lucas Rivera",
                notes: "Pacific Gate resident for floor filtering.",
                installAddress: "Pacific Gate, Floor 32, Downtown San Diego, CA 92101",
                buildingName: pacificGateBuildingName,
                floor: "Floor 32",
                customerPhone: "(619) 555-0108",
                customerEmail: "lucas@example.com",
                serviceType: ServiceRequestType.newInstall.rawValue,
                requestStatus: ServiceRequestStatus.booked.rawValue,
                serviceRequestSummary: "Install entry, hallway, and living area HomeKit accessories.",
                appointmentWindow: "Tuesday, 1:00 PM - 3:00 PM",
                accessNotes: "Router cabinet is in hallway closet.",
                wifiNetworkName: "CortezHill-Test",
                routerModel: "Asus ZenWiFi AX",
                requestedDevices: "Entry camera, hallway sensor, living area switch",
                prepNotes: "Bring cable labels and extra adhesive strips.",
                installNotes: "Install notes for entry, hallway, and living area."
            ),
            Client(
                name: "Isabella Chen",
                notes: "Pacific Gate resident for floor filtering.",
                installAddress: "Pacific Gate, Floor 38, Downtown San Diego, CA 92101",
                buildingName: pacificGateBuildingName,
                floor: "Floor 38",
                customerPhone: "(619) 555-0109",
                customerEmail: "isabella@example.com",
                serviceType: ServiceRequestType.troubleshooting.rawValue,
                requestStatus: ServiceRequestStatus.prepNeeded.rawValue,
                serviceRequestSummary: "Diagnose weak device response near the hallway router cabinet.",
                appointmentWindow: "Waiting on client availability",
                accessNotes: "Ask client to keep router cabinet accessible.",
                wifiNetworkName: "Ballpark-Test",
                routerModel: "Eero Max 7",
                requestedDevices: "Router cabinet review, hallway sensor, camera response check",
                supportNotes: "Compare HomeKit status with local network scan.",
                installNotes: "Condo install with router cabinet in hallway."
            ),
            Client(
                name: "Daniel Cooper",
                notes: "Pacific Gate resident for a small setup.",
                installAddress: "Pacific Gate, Floor 38, Downtown San Diego, CA 92101",
                buildingName: pacificGateBuildingName,
                floor: "Floor 38",
                customerPhone: "(619) 555-0110",
                customerEmail: "daniel@example.com",
                serviceType: ServiceRequestType.newInstall.rawValue,
                requestStatus: ServiceRequestStatus.complete.rawValue,
                serviceRequestSummary: "Complete a small-space setup with simple device coverage.",
                appointmentWindow: "Completed service",
                accessNotes: "No special access needed for follow-up.",
                wifiNetworkName: "SeaportStudio-Test",
                routerModel: "Google Nest Wifi",
                requestedDevices: "Studio camera and smart plug",
                supportNotes: "Monitor whether the client wants balcony coverage later.",
                handoffNotes: "Client reviewed camera live view and notification settings.",
                installNotes: "Small-space install with simple device coverage."
            )
        ]
    }
}

enum ServiceRequestType: String, CaseIterable, Identifiable {
    case consultation = "Consultation"
    case newInstall = "New Install"
    case troubleshooting = "Troubleshooting"
    case upgrade = "Upgrade"
    case supportVisit = "Support Visit"

    var id: String { rawValue }
}

enum ServiceRequestStatus: String, CaseIterable, Identifiable {
    case newRequest = "New Request"
    case readyToBook = "Ready to Book"
    case booked = "Booked"
    case prepNeeded = "Prep Needed"
    case inProgress = "In Progress"
    case supportFollowUp = "Support Follow-Up"
    case complete = "Complete"

    var id: String { rawValue }
}

struct ClientWorkflowChecklistItem: Identifiable {
    let title: String
    let isComplete: Bool

    var id: String { title }
}

extension Client {
    var serviceTypeValue: ServiceRequestType {
        get { ServiceRequestType(rawValue: serviceType) ?? .newInstall }
        set { serviceType = newValue.rawValue }
    }

    var requestStatusValue: ServiceRequestStatus {
        get { ServiceRequestStatus(rawValue: requestStatus) ?? .newRequest }
        set { requestStatus = newValue.rawValue }
    }

    var contactSummary: String {
        [customerPhone, customerEmail]
            .map(\.trimmedForWorkflow)
            .filter { !$0.isEmpty }
            .joined(separator: " • ")
    }

    var serviceLocationSummary: String {
        [buildingName, floor, installAddress]
            .map(\.trimmedForWorkflow)
            .filter { !$0.isEmpty }
            .joined(separator: " • ")
    }

    var intakeChecklist: [ClientWorkflowChecklistItem] {
        [
            ClientWorkflowChecklistItem(title: "Customer name", isComplete: !name.trimmedForWorkflow.isEmpty),
            ClientWorkflowChecklistItem(title: "Phone or email", isComplete: !customerPhone.trimmedForWorkflow.isEmpty || !customerEmail.trimmedForWorkflow.isEmpty),
            ClientWorkflowChecklistItem(title: "Install address", isComplete: !installAddress.trimmedForWorkflow.isEmpty),
            ClientWorkflowChecklistItem(title: "Service type", isComplete: !serviceType.trimmedForWorkflow.isEmpty),
            ClientWorkflowChecklistItem(title: "Request summary", isComplete: !serviceRequestSummary.trimmedForWorkflow.isEmpty)
        ]
    }

    var appointmentChecklist: [ClientWorkflowChecklistItem] {
        [
            ClientWorkflowChecklistItem(title: "Appointment window", isComplete: !appointmentWindow.trimmedForWorkflow.isEmpty),
            ClientWorkflowChecklistItem(title: "Access instructions", isComplete: !accessNotes.trimmedForWorkflow.isEmpty),
            ClientWorkflowChecklistItem(title: "Network details", isComplete: !wifiNetworkName.trimmedForWorkflow.isEmpty || !routerModel.trimmedForWorkflow.isEmpty),
            ClientWorkflowChecklistItem(title: "Device plan", isComplete: !requestedDevices.trimmedForWorkflow.isEmpty || !devices.isEmpty),
            ClientWorkflowChecklistItem(title: "Prep notes", isComplete: !prepNotes.trimmedForWorkflow.isEmpty)
        ]
    }

    var supportChecklist: [ClientWorkflowChecklistItem] {
        [
            ClientWorkflowChecklistItem(title: "Install notes", isComplete: !installNotes.trimmedForWorkflow.isEmpty),
            ClientWorkflowChecklistItem(title: "Support notes", isComplete: !supportNotes.trimmedForWorkflow.isEmpty),
            ClientWorkflowChecklistItem(title: "Handoff notes", isComplete: !handoffNotes.trimmedForWorkflow.isEmpty),
            ClientWorkflowChecklistItem(title: "Tracked devices", isComplete: !devices.isEmpty)
        ]
    }

    var intakeCompletionCount: Int {
        intakeChecklist.filter(\.isComplete).count
    }

    var appointmentCompletionCount: Int {
        appointmentChecklist.filter(\.isComplete).count
    }

    var supportCompletionCount: Int {
        supportChecklist.filter(\.isComplete).count
    }

    var intakeCompletionText: String {
        "\(intakeCompletionCount)/\(intakeChecklist.count)"
    }

    var appointmentCompletionText: String {
        "\(appointmentCompletionCount)/\(appointmentChecklist.count)"
    }

    var supportCompletionText: String {
        "\(supportCompletionCount)/\(supportChecklist.count)"
    }

    var nextServiceStep: String {
        if intakeCompletionCount < intakeChecklist.count {
            return "Finish customer intake"
        }

        if requestStatusValue == .readyToBook {
            return "Book the appointment"
        }

        if appointmentCompletionCount < appointmentChecklist.count {
            return "Prepare for appointment"
        }

        if supportCompletionCount < supportChecklist.count {
            return "Clarify support and handoff"
        }

        return "Ready for paid work"
    }
}

private extension String {
    var trimmedForWorkflow: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
