import SwiftUI

struct AdminPortalView: View {
    @StateObject private var model: AdminPortalViewModel
    @State private var selectedSection: AdminPortalSection = .leads
    @State private var email = ""
    @State private var password = ""

    init(model: AdminPortalViewModel = AdminPortalViewModel()) {
        _model = StateObject(wrappedValue: model)
    }

    var body: some View {
        List {
            if model.isSignedIn {
                summarySection
                sectionPicker
                selectedContentSection
            } else {
                loginSection
            }

            if let errorMessage = model.errorMessage {
                Section {
                    Text(errorMessage)
                        .foregroundStyle(Color.imnextWarning)
                }
                .listRowBackground(Color.imnextCardBackground)
            }
        }
        .listStyle(.insetGrouped)
        .imnextWhiteScreen()
        .navigationTitle("Admin Portal")
        .imnextNavigationBar()
        .toolbar {
            if model.isSignedIn {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Sign Out") {
                        model.signOut()
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task {
                            await model.refresh()
                        }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .accessibilityLabel("Refresh Admin Data")
                    .disabled(model.isLoading)
                }
            }
        }
        .tint(Color.brandOrange)
    }

    private var loginSection: some View {
        Section {
            TextField("Email", text: $email)
                .textContentType(.username)
                .textInputAutocapitalization(.never)
                .keyboardType(.emailAddress)
                .autocorrectionDisabled()

            SecureField("Password", text: $password)
                .textContentType(.password)

            Button {
                Task {
                    await model.signIn(email: email, password: password)
                }
            } label: {
                HStack {
                    Text(model.isSigningIn ? "Signing In..." : "Sign In")
                    Spacer()
                    Image(systemName: "lock.open.fill")
                }
            }
            .disabled(model.isSigningIn || email.isEmpty || password.isEmpty)
        } header: {
            Text("Admin Login")
        } footer: {
            Text("Uses the local IMNEXT backend at 127.0.0.1:3000.")
        }
        .listRowBackground(Color.imnextCardBackground)
        .foregroundStyle(Color.imnextPrimaryText)
    }

    private var summarySection: some View {
        Section {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 118), spacing: 10)], spacing: 10) {
                AdminMetricView(title: "Leads", value: model.snapshot.leads.count, systemImage: "tray.full.fill")
                AdminMetricView(title: "Clients", value: model.snapshot.clients.count, systemImage: "person.2.fill")
                AdminMetricView(title: "Jobs", value: model.snapshot.jobs.count, systemImage: "wrench.and.screwdriver.fill")
                AdminMetricView(title: "Devices", value: model.snapshot.devices.count, systemImage: "sensor.tag.radiowaves.forward.fill")
                AdminMetricView(title: "Notes", value: model.snapshot.notes.count, systemImage: "note.text")
                AdminMetricView(title: "Accounts", value: model.snapshot.businessAccounts.count, systemImage: "building.2.fill")
            }
            .padding(.vertical, 4)

            if model.isLoading {
                HStack {
                    ProgressView()
                    Text("Refreshing admin data")
                        .foregroundStyle(Color.imnextSecondaryText)
                }
            }
        } header: {
            Text(model.user?.email ?? "Admin")
        }
        .listRowBackground(Color.imnextCardBackground)
    }

    private var sectionPicker: some View {
        Section {
            Picker("Admin Section", selection: $selectedSection) {
                ForEach(AdminPortalSection.allCases) { section in
                    Text(section.title).tag(section)
                }
            }
            .pickerStyle(.segmented)
        }
        .listRowBackground(Color.imnextCardBackground)
    }

    @ViewBuilder
    private var selectedContentSection: some View {
        switch selectedSection {
        case .leads:
            Section("Leads") {
                if model.snapshot.leads.isEmpty {
                    AdminEmptyRow(message: "No leads yet.")
                } else {
                    ForEach(model.snapshot.leads) { lead in
                        AdminLeadRow(lead: lead)
                    }
                }
            }
            .listRowBackground(Color.imnextCardBackground)
        case .clients:
            Section("Clients") {
                if model.snapshot.clients.isEmpty {
                    AdminEmptyRow(message: "No clients yet.")
                } else {
                    ForEach(model.snapshot.clients) { client in
                        AdminClientRow(client: client)
                    }
                }
            }
            .listRowBackground(Color.imnextCardBackground)
        case .jobs:
            Section("Jobs") {
                if model.snapshot.jobs.isEmpty {
                    AdminEmptyRow(message: "No jobs yet.")
                } else {
                    ForEach(model.snapshot.jobs) { job in
                        AdminJobRow(job: job)
                    }
                }
            }
            .listRowBackground(Color.imnextCardBackground)
        case .devices:
            Section("Devices") {
                if model.snapshot.devices.isEmpty {
                    AdminEmptyRow(message: "No devices yet.")
                } else {
                    ForEach(model.snapshot.devices) { device in
                        AdminDeviceRow(device: device)
                    }
                }
            }
            .listRowBackground(Color.imnextCardBackground)
        case .notes:
            Section("Notes") {
                if model.snapshot.notes.isEmpty {
                    AdminEmptyRow(message: "No notes yet.")
                } else {
                    ForEach(model.snapshot.notes) { note in
                        AdminNoteRow(note: note)
                    }
                }
            }
            .listRowBackground(Color.imnextCardBackground)
        case .accounts:
            Section("Business Accounts") {
                if model.snapshot.businessAccounts.isEmpty {
                    AdminEmptyRow(message: "No account references yet.")
                } else {
                    ForEach(model.snapshot.businessAccounts) { account in
                        AdminBusinessAccountRow(account: account)
                    }
                }
            }
            .listRowBackground(Color.imnextCardBackground)
        }
    }
}

private enum AdminPortalSection: String, CaseIterable, Identifiable {
    case leads
    case clients
    case jobs
    case devices
    case notes
    case accounts

    var id: String { rawValue }

    var title: String {
        switch self {
        case .leads:
            return "Leads"
        case .clients:
            return "Clients"
        case .jobs:
            return "Jobs"
        case .devices:
            return "Devices"
        case .notes:
            return "Notes"
        case .accounts:
            return "Accounts"
        }
    }
}

final class AdminPortalViewModel: ObservableObject {
    @Published private(set) var user: IMNEXTAdminUser?
    @Published private(set) var snapshot = IMNEXTAdminSnapshot()
    @Published private(set) var isSigningIn = false
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    private let api: IMNEXTAdminAPI
    private var token: String?

    init(api: IMNEXTAdminAPI = .shared) {
        self.api = api
    }

    var isSignedIn: Bool {
        token != nil
    }

    @MainActor
    func signIn(email: String, password: String) async {
        isSigningIn = true
        errorMessage = nil
        defer { isSigningIn = false }

        do {
            let response = try await api.login(email: email, password: password)

            guard response.user.role == "super_admin" || response.user.role == "employee" else {
                errorMessage = "This account is not allowed to view admin data."
                return
            }

            token = response.token
            user = response.user
            await refresh()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    func refresh() async {
        guard let token else {
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            snapshot = try await api.loadSnapshot(token: token)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    func signOut() {
        token = nil
        user = nil
        snapshot = IMNEXTAdminSnapshot()
        errorMessage = nil
    }
}

private struct AdminMetricView: View {
    let title: String
    let value: Int
    let systemImage: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: systemImage)
                .foregroundStyle(Color.brandOrange)

            Text("\(value)")
                .font(.title2.weight(.bold))
                .foregroundStyle(Color.imnextPrimaryText)

            Text(title)
                .font(.caption)
                .foregroundStyle(Color.imnextSecondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.imnextBackground)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct AdminLeadRow: View {
    let lead: IMNEXTAdminLead

    var body: some View {
        AdminStackedRow(
            title: lead.displayName,
            subtitle: lead.contactLine,
            detail: lead.serviceInterest ?? lead.message,
            status: lead.status,
            systemImage: "tray.full.fill"
        )
    }
}

private struct AdminClientRow: View {
    let client: IMNEXTAdminClient

    var body: some View {
        AdminStackedRow(
            title: client.displayName,
            subtitle: [client.email, client.phone].compactMap { $0 }.joined(separator: "  "),
            detail: client.companyName,
            status: client.status,
            systemImage: "person.crop.circle.fill"
        )
    }
}

private struct AdminJobRow: View {
    let job: IMNEXTAdminJob

    var body: some View {
        AdminStackedRow(
            title: job.title,
            subtitle: job.client?.displayName,
            detail: job.summary ?? job.scheduledFor,
            status: job.status,
            systemImage: "wrench.and.screwdriver.fill"
        )
    }
}

private struct AdminDeviceRow: View {
    let device: IMNEXTAdminDevice

    var body: some View {
        AdminStackedRow(
            title: device.name,
            subtitle: [device.manufacturer, device.model].compactMap { $0 }.joined(separator: " "),
            detail: device.client?.displayName ?? device.job?.title,
            status: device.type,
            systemImage: "sensor.tag.radiowaves.forward.fill"
        )
    }
}

private struct AdminNoteRow: View {
    let note: IMNEXTAdminJobNote

    var body: some View {
        AdminStackedRow(
            title: note.job?.title ?? "Job Note",
            subtitle: note.client?.displayName,
            detail: note.body,
            status: note.author?.email,
            systemImage: "note.text"
        )
    }
}

private struct AdminBusinessAccountRow: View {
    let account: IMNEXTBusinessAccount

    var body: some View {
        AdminStackedRow(
            title: account.name,
            subtitle: account.provider,
            detail: account.accountIdentifier,
            status: account.category,
            systemImage: "building.2.fill"
        )
    }
}

private struct AdminStackedRow: View {
    let title: String
    let subtitle: String?
    let detail: String?
    let status: String?
    let systemImage: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: systemImage)
                .font(.headline)
                .foregroundStyle(Color.brandOrange)
                .frame(width: 28, height: 28)

            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(Color.imnextPrimaryText)

                    Spacer(minLength: 8)

                    if let status, !status.isEmpty {
                        Text(status.replacingOccurrences(of: "_", with: " "))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.brandOrange)
                            .lineLimit(1)
                    }
                }

                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(Color.imnextSecondaryText)
                }

                if let detail, !detail.isEmpty {
                    Text(detail)
                        .font(.footnote)
                        .foregroundStyle(Color.imnextSecondaryText)
                        .lineLimit(3)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

private struct AdminEmptyRow: View {
    let message: String

    var body: some View {
        Text(message)
            .foregroundStyle(Color.imnextSecondaryText)
            .padding(.vertical, 8)
    }
}

#Preview {
    NavigationStack {
        AdminPortalView()
    }
}
