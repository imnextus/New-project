import SwiftUI
import SwiftData

struct TasksView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \TaskItem.createdAt, order: .reverse) private var tasks: [TaskItem]
    @State private var isShowingAddTask = false

    var body: some View {
        NavigationStack {
            Group {
                if tasks.isEmpty {
                    EmptyStateView(
                        systemImage: "checklist",
                        title: "No Tasks Yet",
                        message: "Tap the plus button to add your first task."
                    )
                } else {
                    List {
                        ForEach(tasks) { task in
                            TaskRowView(task: task)
                        }
                        .onDelete(perform: deleteTasks)
                    }
                    .listStyle(.insetGrouped)
                    .imnextWhiteScreen()
                }
            }
            .navigationTitle("Tasks")
            .imnextNavigationBar()
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isShowingAddTask = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add Task")
                }
            }
            .tint(Color.brandOrange)
            .sheet(isPresented: $isShowingAddTask) {
                AddTaskView()
            }
        }
    }

    private func deleteTasks(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(tasks[index])
        }
    }
}

#Preview {
    TasksView()
        .modelContainer(for: [TaskItem.self], inMemory: true)
}

private struct TaskRowView: View {
    @Bindable var task: TaskItem

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Button {
                task.isComplete.toggle()
            } label: {
                Image(systemName: task.isComplete ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(task.isComplete ? Color.brandOrange : Color.imnextSecondaryText)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(task.isComplete ? "Mark task incomplete" : "Mark task complete")

            VStack(alignment: .leading, spacing: 6) {
                Text(task.title)
                    .font(.headline)
                    .strikethrough(task.isComplete)
                    .foregroundStyle(task.isComplete ? Color.imnextSecondaryText : Color.imnextPrimaryText)

                if !task.notes.isEmpty {
                    Text(task.notes)
                        .font(.subheadline)
                        .foregroundStyle(Color.imnextSecondaryText)
                        .lineLimit(3)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

private struct AddTaskView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var title = ""
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Task") {
                    TextField("Task title", text: $title)
                        .textInputAutocapitalization(.sentences)

                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle("Add Task")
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
                        saveTask()
                    }
                    .disabled(title.trimmed.isEmpty)
                }
            }
            .tint(Color.brandOrange)
        }
    }

    private func saveTask() {
        let task = TaskItem(
            title: title.trimmed,
            notes: notes.trimmed
        )

        modelContext.insert(task)
        dismiss()
    }
}

private extension String {
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
