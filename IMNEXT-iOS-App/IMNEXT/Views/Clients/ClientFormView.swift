import SwiftUI
import SwiftData

struct ClientFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = ClientFormViewModel()

    var body: some View {
        NavigationStack {
            Form {
                Section("Customer Intake") {
                    TextField("Customer name", text: $viewModel.name)
                        .textInputAutocapitalization(.words)

                    TextField("Phone", text: $viewModel.customerPhone)
                        .keyboardType(.phonePad)
                        .textContentType(.telephoneNumber)

                    TextField("Email", text: $viewModel.customerEmail)
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    Picker("Service type", selection: $viewModel.serviceType) {
                        ForEach(ServiceRequestType.allCases) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }

                    Picker("Request status", selection: $viewModel.requestStatus) {
                        ForEach(ServiceRequestStatus.allCases) { status in
                            Text(status.rawValue).tag(status)
                        }
                    }

                    TextField("What paid work is the customer asking for?", text: $viewModel.serviceRequestSummary, axis: .vertical)
                        .textInputAutocapitalization(.sentences)
                        .lineLimit(3...6)
                }

                Section("Service Location") {
                    TextField("Install address", text: $viewModel.installAddress, axis: .vertical)
                        .textInputAutocapitalization(.words)
                        .lineLimit(2...4)

                    TextField("Building name", text: $viewModel.buildingName)
                        .textInputAutocapitalization(.words)

                    TextField("Floor", text: $viewModel.floor)
                        .textInputAutocapitalization(.words)
                }

                Section("Appointment Preparation") {
                    TextField("Appointment window", text: $viewModel.appointmentWindow, axis: .vertical)
                        .textInputAutocapitalization(.sentences)
                        .lineLimit(2...4)

                    TextField("Access, parking, gate, or lobby notes", text: $viewModel.accessNotes, axis: .vertical)
                        .textInputAutocapitalization(.sentences)
                        .lineLimit(3...6)

                    TextField("Wi-Fi network name", text: $viewModel.wifiNetworkName)
                        .textInputAutocapitalization(.never)

                    TextField("Router model", text: $viewModel.routerModel)
                        .textInputAutocapitalization(.words)

                    TextField("Requested devices or rooms", text: $viewModel.requestedDevices, axis: .vertical)
                        .textInputAutocapitalization(.sentences)
                        .lineLimit(3...6)

                    TextField("Installer prep notes", text: $viewModel.prepNotes, axis: .vertical)
                        .textInputAutocapitalization(.sentences)
                        .lineLimit(3...6)
                }

                Section("Support Clarity") {
                    TextField("Support concern or success criteria", text: $viewModel.supportNotes, axis: .vertical)
                        .textInputAutocapitalization(.sentences)
                        .lineLimit(3...6)

                    TextField("Client handoff notes", text: $viewModel.handoffNotes, axis: .vertical)
                        .textInputAutocapitalization(.sentences)
                        .lineLimit(3...6)

                    TextField("Final install notes", text: $viewModel.installNotes, axis: .vertical)
                        .textInputAutocapitalization(.sentences)
                        .lineLimit(4...8)
                }

                Section("Notes") {
                    TextField("General client notes", text: $viewModel.notes, axis: .vertical)
                        .textInputAutocapitalization(.sentences)
                        .lineLimit(4...8)
                }
            }
            .navigationTitle("New Service Request")
            .navigationBarTitleDisplayMode(.inline)
            .imnextWhiteScreen()
            .imnextNavigationBar()
            .tint(Color.brandOrange)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveClient()
                    }
                    .disabled(!viewModel.canSave)
                }
            }
        }
    }

    private func saveClient() {
        modelContext.insert(viewModel.makeClient())
        dismiss()
    }
}

#Preview {
    ClientFormView()
        .modelContainer(for: [Client.self, SmartHomeDevice.self], inMemory: true)
}
