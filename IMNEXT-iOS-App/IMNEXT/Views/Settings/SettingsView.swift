import SwiftUI
import SwiftData

struct SettingsView: View {
    @Query private var staffMembers: [StaffMember]
    @AppStorage(IMNEXTScreenMode.storageKey) private var screenModeRawValue = IMNEXTScreenMode.daytime.rawValue

    private var selectedScreenMode: IMNEXTScreenMode {
        IMNEXTScreenMode(rawValue: screenModeRawValue) ?? .daytime
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Appearance") {
                    Picker("Screen Mode", selection: screenModeBinding) {
                        ForEach(IMNEXTScreenMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    Text(selectedScreenMode.detail)
                        .font(.subheadline)
                        .foregroundStyle(Color.imnextSecondaryText)
                }
                .listRowBackground(Color.imnextCardBackground)
                .foregroundStyle(Color.imnextPrimaryText)

                Section("Local App") {
                    LabeledContent("Launch Access", value: "No sign in required")
                    LabeledContent("Storage", value: "On this iPhone")
                }
                .listRowBackground(Color.imnextCardBackground)
                .foregroundStyle(Color.imnextPrimaryText)

                Section("Team") {
                    NavigationLink {
                        StaffListView()
                    } label: {
                        LabeledContent("Staff", value: "\(staffMembers.count)")
                    }
                }
                .listRowBackground(Color.imnextCardBackground)
                .foregroundStyle(Color.imnextPrimaryText)

                Section("App") {
                    LabeledContent("Version", value: "1.0")
                }
                .listRowBackground(Color.imnextCardBackground)
                .foregroundStyle(Color.imnextPrimaryText)
            }
            .imnextWhiteScreen()
            .navigationTitle("Settings")
            .imnextNavigationBar()
        }
    }

    private var screenModeBinding: Binding<IMNEXTScreenMode> {
        Binding {
            selectedScreenMode
        } set: { newMode in
            screenModeRawValue = newMode.rawValue
        }
    }
}

#Preview {
    SettingsView()
        .modelContainer(for: [StaffMember.self], inMemory: true)
}
