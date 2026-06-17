import SwiftUI

struct JournalView: View {
    var body: some View {
        NavigationStack {
            EmptyStateView(
                systemImage: "book.closed.fill",
                title: "Journal",
                message: "A simple local journal can be added after clients and tasks."
            )
            .navigationTitle("Journal")
            .imnextNavigationBar()
        }
    }
}

#Preview {
    JournalView()
}
