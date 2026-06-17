import SwiftUI
import SwiftData

struct ClientListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Client.createdAt, order: .reverse) private var clients: [Client]
    @State private var isShowingAddClient = false
    @State private var selectedFloor = Self.allFloorsTab

    private static let allFloorsTab = "All"

    var body: some View {
        NavigationStack {
            Group {
                if clients.isEmpty {
                    EmptyStateView(
                        systemImage: "house.badge.plus",
                        title: "No Service Requests Yet",
                        message: "Add a customer request to start tracking intake, booking, prep, and support notes."
                    )
                } else {
                    List {
                        Section {
                            ClientOverviewCard(
                                customerCount: clients.count,
                                readyCount: readyToBookCount,
                                bookedCount: bookedCount,
                                supportCount: supportCount
                            )
                        }
                        .listRowInsets(EdgeInsets(top: 8, leading: 18, bottom: 8, trailing: 18))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)

                        if !floorTabs.isEmpty {
                            Section {
                                FloorFilterBar(
                                    floors: [Self.allFloorsTab] + floorTabs,
                                    selectedFloor: $selectedFloor
                                )
                            } header: {
                                Text(Client.pacificGateBuildingName)
                            }
                            .listRowInsets(EdgeInsets(top: 4, leading: 18, bottom: 8, trailing: 18))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                        }

                        if filteredClients.isEmpty {
                            Section {
                                EmptyStateView(
                                    systemImage: "building.2",
                                    title: "No Clients On This Floor",
                                    message: "Add a client or choose another floor tab."
                                )
                            }
                        } else {
                            ForEach(filteredClients) { client in
                                NavigationLink {
                                    ClientDetailView(client: client)
                                } label: {
                                    ClientRowView(client: client)
                                }
                                .listRowInsets(EdgeInsets(top: 6, leading: 18, bottom: 6, trailing: 18))
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                            }
                            .onDelete(perform: deleteClients)
                        }
                    }
                    .listStyle(.plain)
                    .imnextWhiteScreen()
                }
            }
            .navigationTitle("Customers")
            .imnextNavigationBar()
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isShowingAddClient = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add Service Request")
                }
            }
            .tint(Color.brandOrange)
            .sheet(isPresented: $isShowingAddClient) {
                ClientFormView()
            }
        }
    }

    private var filteredClients: [Client] {
        if selectedFloor == Self.allFloorsTab {
            return clients
        }

        return clients.filter {
            $0.buildingName.normalizedForComparison == Client.pacificGateBuildingName.normalizedForComparison &&
            $0.floor == selectedFloor
        }
    }

    private var floorTabs: [String] {
        let pacificGateFloors = clients
            .filter { $0.buildingName.normalizedForComparison == Client.pacificGateBuildingName.normalizedForComparison }
            .map(\.floor)
            .filter { !$0.trimmed.isEmpty }

        return Array(Set(pacificGateFloors)).sorted(by: sortFloors)
    }

    private var readyToBookCount: Int {
        clients.filter { $0.requestStatusValue == .readyToBook }.count
    }

    private var bookedCount: Int {
        clients.filter { [.booked, .prepNeeded, .inProgress].contains($0.requestStatusValue) }.count
    }

    private var supportCount: Int {
        clients.filter { $0.requestStatusValue == .supportFollowUp }.count
    }

    private func sortFloors(_ first: String, _ second: String) -> Bool {
        switch (floorNumber(first), floorNumber(second)) {
        case let (firstNumber?, secondNumber?):
            return firstNumber < secondNumber
        case (.some, nil):
            return true
        case (nil, .some):
            return false
        case (nil, nil):
            return first.localizedCaseInsensitiveCompare(second) == .orderedAscending
        }
    }

    private func floorNumber(_ floor: String) -> Int? {
        let digits = floor.filter(\.isNumber)
        return Int(digits)
    }

    private func deleteClients(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(filteredClients[index])
        }
    }
}

private struct ClientOverviewCard: View {
    let customerCount: Int
    let readyCount: Int
    let bookedCount: Int
    let supportCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Service Work")
                        .font(.title2.bold())
                        .foregroundStyle(Color.imnextPrimaryText)

                    Text("Customer intake, booking readiness, appointment prep, and support follow-up.")
                        .font(.subheadline)
                        .foregroundStyle(Color.imnextSecondaryText)
                }

                Spacer()

                Image(systemName: "house.lodge.fill")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color.imnextOnAccent)
                    .frame(width: 40, height: 40)
                    .background(Color.brandOrange, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .accessibilityHidden(true)
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ClientOverviewMetric(title: "Customers", value: "\(customerCount)")
                ClientOverviewMetric(title: "Ready", value: "\(readyCount)")
                ClientOverviewMetric(title: "Booked", value: "\(bookedCount)")
                ClientOverviewMetric(title: "Support", value: "\(supportCount)")
            }
        }
        .padding(16)
        .background(Color.imnextCardBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.imnextBorder.opacity(0.72), lineWidth: 1)
        }
    }
}

private struct ClientOverviewMetric: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.headline)
                .foregroundStyle(Color.imnextPrimaryText)

            Text(title)
                .font(.caption)
                .foregroundStyle(Color.imnextSecondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.imnextAccentBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct FloorFilterBar: View {
    let floors: [String]
    @Binding var selectedFloor: String

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(floors, id: \.self) { floor in
                    Button {
                        selectedFloor = floor
                    } label: {
                        Label(floor, systemImage: floor == "All" ? "square.grid.2x2.fill" : "building.2.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(selectedFloor == floor ? Color.imnextOnAccent : Color.imnextPrimaryText)
                            .lineLimit(1)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                selectedFloor == floor ? Color.brandOrange : Color.imnextCardBackground,
                                in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                            )
                            .overlay {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(Color.imnextBorder.opacity(0.65), lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 4)
        }
    }
}

private extension String {
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var normalizedForComparison: String {
        trimmed.lowercased()
    }
}

#Preview {
    ClientListView()
        .modelContainer(for: [Client.self, SmartHomeDevice.self], inMemory: true)
}
