import SwiftUI
import SwiftData

struct GoalsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \GoalItem.createdAt, order: .reverse) private var goals: [GoalItem]
    @State private var isShowingAddGoal = false

    var body: some View {
        NavigationStack {
            Group {
                if goals.isEmpty {
                    EmptyStateView(
                        systemImage: "target",
                        title: "No Goals Yet",
                        message: "Tap the plus button to add your first goal."
                    )
                } else {
                    List {
                        ForEach(goals) { goal in
                            GoalRowView(goal: goal)
                        }
                        .onDelete(perform: deleteGoals)
                    }
                    .listStyle(.insetGrouped)
                    .imnextWhiteScreen()
                }
            }
            .navigationTitle("Goals")
            .imnextNavigationBar()
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isShowingAddGoal = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add Goal")
                }
            }
            .tint(Color.brandOrange)
            .sheet(isPresented: $isShowingAddGoal) {
                AddGoalView()
            }
        }
    }

    private func deleteGoals(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(goals[index])
        }
    }
}

#Preview {
    GoalsView()
        .modelContainer(for: [GoalItem.self], inMemory: true)
}

private struct GoalRowView: View {
    @Bindable var goal: GoalItem

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Button {
                goal.isComplete.toggle()
            } label: {
                Image(systemName: goal.isComplete ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(goal.isComplete ? Color.brandOrange : Color.imnextSecondaryText)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(goal.isComplete ? "Mark goal incomplete" : "Mark goal complete")

            VStack(alignment: .leading, spacing: 6) {
                Text(goal.title)
                    .font(.headline)
                    .strikethrough(goal.isComplete)
                    .foregroundStyle(goal.isComplete ? Color.imnextSecondaryText : Color.imnextPrimaryText)

                if !goal.notes.isEmpty {
                    Text(goal.notes)
                        .font(.subheadline)
                        .foregroundStyle(Color.imnextSecondaryText)
                        .lineLimit(3)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

private struct AddGoalView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var title = ""
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Goal") {
                    TextField("Goal title", text: $title)
                        .textInputAutocapitalization(.sentences)

                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle("Add Goal")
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
                        saveGoal()
                    }
                    .disabled(title.trimmed.isEmpty)
                }
            }
            .tint(Color.brandOrange)
        }
    }

    private func saveGoal() {
        let goal = GoalItem(
            title: title.trimmed,
            notes: notes.trimmed
        )

        modelContext.insert(goal)
        dismiss()
    }
}

private extension String {
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
