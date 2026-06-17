import SwiftUI

struct InstallerSetupView: View {
    @State private var completedStepIDs: Set<Int> = []
    @State private var selectedStepID = InstallerSetupStep.steps.first?.id ?? 1
    @State private var installNotes = ""

    private let steps = InstallerSetupStep.steps

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    homeKitSetupCard
                    progressCard
                    stepList
                    notesCard
                }
                .padding(20)
            }
            .imnextAppBackground()
            .navigationTitle("Install Setup")
            .imnextNavigationBar()
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Reset") {
                        resetSetup()
                    }
                    .disabled(completedStepIDs.isEmpty && installNotes.isEmpty)
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Appointment Prep")
                .font(.largeTitle.bold())
                .foregroundStyle(Color.brandOrange)

            Text("Use this before and during a HomeKit service appointment so paid work is ready, tested, and clearly handed off.")
                .font(.body)
                .foregroundStyle(Color.imnextSecondaryText)
        }
    }

    private var progressCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Setup Progress", systemImage: "checklist.checked")
                    .font(.headline)

                Spacer()

                Text("\(completedStepIDs.count)/\(steps.count)")
                    .font(.headline)
                    .foregroundStyle(Color.brandOrange)
            }

            ProgressView(value: Double(completedStepIDs.count), total: Double(steps.count))
                .tint(Color.brandOrange)

            Text(progressMessage)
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

    private var homeKitSetupCard: some View {
        NavigationLink {
            HomeKitSetupView()
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "house.badge.wifi")
                    .font(.title2)
                    .foregroundStyle(Color.brandOrange)
                    .frame(width: 32)

                VStack(alignment: .leading, spacing: 6) {
                    Text("HomeKit Setup")
                        .font(.headline)
                        .foregroundStyle(Color.imnextPrimaryText)

                    Text("Open the HomeKit configuration package for home, room, accessory, and handoff checks.")
                        .font(.subheadline)
                        .foregroundStyle(Color.imnextSecondaryText)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.imnextSecondaryText)
            }
            .padding()
            .background(Color.imnextCardBackground, in: RoundedRectangle(cornerRadius: 16))
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.brandOrange.opacity(0.22), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }

    private var stepList: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("On-Screen Setup")
                .font(.headline)

            ForEach(steps) { step in
                InstallerStepCard(
                    step: step,
                    isSelected: selectedStepID == step.id,
                    isComplete: completedStepIDs.contains(step.id),
                    toggleCompletion: {
                        toggleCompletion(for: step)
                    },
                    selectStep: {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedStepID = step.id
                        }
                    }
                )
            }
        }
    }

    private var notesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Installer Notes", systemImage: "square.and.pencil")
                .font(.headline)

            TextField("Add anything the installer should remember before handoff.", text: $installNotes, axis: .vertical)
                .lineLimit(4...8)
                .textFieldStyle(.roundedBorder)
        }
        .padding()
        .background(Color.imnextAccentBackground, in: RoundedRectangle(cornerRadius: 16))
    }

    private var progressMessage: String {
        if completedStepIDs.count == steps.count {
            return "Install setup is ready for client handoff."
        }

        if completedStepIDs.isEmpty {
            return "Start with the service request, then confirm access and network details."
        }

        return "Keep going until every installer step is checked off."
    }

    private func toggleCompletion(for step: InstallerSetupStep) {
        if completedStepIDs.contains(step.id) {
            completedStepIDs.remove(step.id)
        } else {
            completedStepIDs.insert(step.id)
        }
    }

    private func resetSetup() {
        completedStepIDs.removeAll()
        selectedStepID = steps.first?.id ?? 1
        installNotes = ""
    }
}

private struct InstallerStepCard: View {
    let step: InstallerSetupStep
    let isSelected: Bool
    let isComplete: Bool
    let toggleCompletion: () -> Void
    let selectStep: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                selectStep()
            } label: {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: isComplete ? "checkmark.circle.fill" : "\(step.id).circle")
                        .font(.title2)
                        .foregroundStyle(isComplete ? Color.brandOrange : Color.imnextSecondaryText)
                        .frame(width: 32)

                    VStack(alignment: .leading, spacing: 6) {
                        Text(step.title)
                            .font(.headline)
                            .foregroundStyle(Color.imnextPrimaryText)

                        Text(step.summary)
                            .font(.subheadline)
                            .foregroundStyle(Color.imnextSecondaryText)
                    }

                    Spacer()

                    Image(systemName: isSelected ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.imnextSecondaryText)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isSelected {
                Divider()

                VStack(alignment: .leading, spacing: 8) {
                    ForEach(step.actions, id: \.self) { action in
                        Label(action, systemImage: "circle")
                            .font(.subheadline)
                            .foregroundStyle(Color.imnextPrimaryText)
                    }
                }

                Button {
                    toggleCompletion()
                } label: {
                    Label(isComplete ? "Mark Step Open" : "Mark Step Complete", systemImage: isComplete ? "arrow.uturn.backward.circle" : "checkmark.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.brandOrange)
            }
        }
        .padding()
        .background(Color.imnextCardBackground, in: RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .stroke(isSelected ? Color.brandOrange : Color.brandOrange.opacity(0.18), lineWidth: 1)
        }
        .shadow(color: Color.brandOrange.opacity(isSelected ? 0.12 : 0.06), radius: 10, x: 0, y: 4)
    }
}

private struct InstallerSetupStep: Identifiable {
    let id: Int
    let title: String
    let summary: String
    let actions: [String]

    static let steps = [
        InstallerSetupStep(
            id: 1,
            title: "Review Service Request",
            summary: "Make sure the customer, requested work, and booking status are clear.",
            actions: [
                "Open the client profile.",
                "Confirm the service type and request summary.",
                "Update the status if the job is ready to book."
            ]
        ),
        InstallerSetupStep(
            id: 2,
            title: "Confirm Appointment Access",
            summary: "Lock down the visit window, parking, lobby, gate, and elevator details.",
            actions: [
                "Confirm the appointment window.",
                "Record parking, gate, lobby, or concierge instructions.",
                "Ask whether router cabinets or closets must be unlocked."
            ]
        ),
        InstallerSetupStep(
            id: 3,
            title: "Check Network Readiness",
            summary: "Verify Wi-Fi, router placement, and any network details needed for pairing.",
            actions: [
                "Record the Wi-Fi network name.",
                "Confirm router model and signal strength near install zones.",
                "Flag weak coverage before mounting devices."
            ]
        ),
        InstallerSetupStep(
            id: 4,
            title: "Plan Device Locations",
            summary: "Walk the site and decide where each smart home device should be installed.",
            actions: [
                "List each camera, sensor, hub, or accessory.",
                "Match every device to a room or outside location.",
                "Confirm power, mounting height, and field of view."
            ]
        ),
        InstallerSetupStep(
            id: 5,
            title: "Pair And Name Devices",
            summary: "Add devices to the client setup with clear names the client will recognize.",
            actions: [
                "Pair one device at a time.",
                "Use simple names like Porch Camera or Living Room Sensor.",
                "Write device notes if a setup detail is unusual."
            ]
        ),
        InstallerSetupStep(
            id: 6,
            title: "Test The Install",
            summary: "Confirm the finished setup works before leaving the site.",
            actions: [
                "Test live view, motion, alerts, and automations.",
                "Check that each device appears online.",
                "Fix naming or placement issues before handoff."
            ]
        ),
        InstallerSetupStep(
            id: 7,
            title: "Client Handoff",
            summary: "Review the system with the client and leave clean notes for future service.",
            actions: [
                "Show the client how to use the installed devices.",
                "Add final install notes in the client profile.",
                "Confirm the client knows what changed and what was tested."
            ]
        )
    ]
}

#Preview {
    InstallerSetupView()
}
