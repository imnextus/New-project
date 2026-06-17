import SwiftUI
import SwiftData

struct StaffListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \StaffMember.createdAt) private var staffMembers: [StaffMember]
    @State private var isShowingAddStaff = false

    var body: some View {
        List {
            Section("Staff") {
                ForEach(staffMembers) { staffMember in
                    StaffRowView(staffMember: staffMember)
                }
                .onDelete(perform: deleteStaffMembers)
            }
        }
        .listStyle(.insetGrouped)
        .imnextWhiteScreen()
        .navigationTitle("Staff")
        .imnextNavigationBar()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    isShowingAddStaff = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Add Staff")
            }
        }
        .tint(Color.brandOrange)
        .sheet(isPresented: $isShowingAddStaff) {
            AddStaffView()
        }
    }

    private func deleteStaffMembers(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(staffMembers[index])
        }
    }
}

private struct StaffRowView: View {
    let staffMember: StaffMember

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "person.crop.circle.fill")
                .font(.title2)
                .foregroundStyle(Color.brandOrange)

            VStack(alignment: .leading, spacing: 4) {
                Text(staffMember.name)
                    .font(.headline)

                Text(staffMember.role)
                    .font(.subheadline)
                    .foregroundStyle(Color.imnextSecondaryText)
            }
        }
        .padding(.vertical, 4)
    }
}

private struct AddStaffView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var name = ""
    @State private var role = ""
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Staff Info") {
                    TextField("Name", text: $name)
                        .textInputAutocapitalization(.words)

                    TextField("Role", text: $role)
                        .textInputAutocapitalization(.words)
                }

                Section("Notes") {
                    TextField("Private notes", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle("Add Staff")
            .navigationBarTitleDisplayMode(.inline)
            .imnextWhiteScreen()
            .imnextNavigationBar()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveStaffMember()
                    }
                    .disabled(name.trimmed.isEmpty)
                }
            }
            .tint(Color.brandOrange)
        }
    }

    private func saveStaffMember() {
        let staffMember = StaffMember(
            name: name.trimmed,
            role: role.trimmed.isEmpty ? "Staff" : role.trimmed,
            notes: notes.trimmed
        )

        modelContext.insert(staffMember)
        dismiss()
    }
}

private extension String {
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

#Preview {
    NavigationStack {
        StaffListView()
    }
    .modelContainer(for: [StaffMember.self], inMemory: true)
}
