import Foundation
import Observation

@Observable
final class ClientFormViewModel {
    var name = ""
    var installAddress = ""
    var buildingName = Client.pacificGateBuildingName
    var floor = ""
    var customerPhone = ""
    var customerEmail = ""
    var serviceType = ServiceRequestType.newInstall
    var requestStatus = ServiceRequestStatus.newRequest
    var serviceRequestSummary = ""
    var appointmentWindow = ""
    var accessNotes = ""
    var wifiNetworkName = ""
    var routerModel = ""
    var requestedDevices = ""
    var prepNotes = ""
    var supportNotes = ""
    var handoffNotes = ""
    var installNotes = ""
    var notes = ""

    var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func makeClient() -> Client {
        Client(
            name: name.trimmed,
            notes: notes.trimmed,
            installAddress: installAddress.trimmed,
            buildingName: buildingName.trimmed,
            floor: floor.trimmed,
            customerPhone: customerPhone.trimmed,
            customerEmail: customerEmail.trimmed,
            serviceType: serviceType.rawValue,
            requestStatus: requestStatus.rawValue,
            serviceRequestSummary: serviceRequestSummary.trimmed,
            appointmentWindow: appointmentWindow.trimmed,
            accessNotes: accessNotes.trimmed,
            wifiNetworkName: wifiNetworkName.trimmed,
            routerModel: routerModel.trimmed,
            requestedDevices: requestedDevices.trimmed,
            prepNotes: prepNotes.trimmed,
            supportNotes: supportNotes.trimmed,
            handoffNotes: handoffNotes.trimmed,
            installNotes: installNotes.trimmed
        )
    }
}

private extension String {
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
