import AuthenticationServices
import SwiftUI

struct LivePortalView: View {
    @StateObject private var signInManager = AppleSignInManager()
    @AppStorage(IMNEXTScreenMode.storageKey) private var screenModeRawValue = IMNEXTScreenMode.daytime.rawValue

    private var screenMode: IMNEXTScreenMode {
        IMNEXTScreenMode(rawValue: screenModeRawValue) ?? .daytime
    }

    private var buttonStyle: SignInWithAppleButton.Style {
        screenMode == .daytime ? .black : .white
    }

    var body: some View {
        List {
            Section("Live Account") {
                if let portal = signInManager.portal {
                    accountRows(portal.account)

                    Button(role: .destructive) {
                        signInManager.signOut()
                    } label: {
                        Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                    }
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Connect your IMNEXT website profile.")
                            .font(.headline)
                            .foregroundStyle(Color.imnextPrimaryText)

                        SignInWithAppleButton(.continue) { request in
                            signInManager.prepare(request)
                        } onCompletion: { result in
                            signInManager.complete(result)
                        }
                        .signInWithAppleButtonStyle(buttonStyle)
                        .frame(height: 50)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .accessibilityLabel("Continue with Apple")
                    }
                    .padding(.vertical, 6)
                }

                if signInManager.isLoadingPortal {
                    ProgressView("Loading profile")
                }

                if let errorMessage = signInManager.errorMessage {
                    Text(errorMessage)
                        .font(.callout)
                        .foregroundStyle(.red)
                }
            }
            .listRowBackground(Color.imnextCardBackground)
            .foregroundStyle(Color.imnextPrimaryText)

            if let portal = signInManager.portal {
                Section("Floor Plans") {
                    if portal.floorPlans.isEmpty {
                        Text("No floor plans uploaded yet.")
                            .foregroundStyle(Color.imnextSecondaryText)
                    } else {
                        ForEach(portal.floorPlans) { floorPlan in
                            floorPlanRow(floorPlan)
                        }
                    }
                }
                .listRowBackground(Color.imnextCardBackground)
                .foregroundStyle(Color.imnextPrimaryText)

                Section("Device Orders") {
                    if portal.deviceOrders.isEmpty {
                        Text("No device orders yet.")
                            .foregroundStyle(Color.imnextSecondaryText)
                    } else {
                        ForEach(portal.deviceOrders) { order in
                            deviceOrderRow(order)
                        }
                    }
                }
                .listRowBackground(Color.imnextCardBackground)
                .foregroundStyle(Color.imnextPrimaryText)
            }
        }
        .imnextWhiteScreen()
        .navigationTitle("Live Portal")
        .toolbar {
            if signInManager.portal != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task {
                            await signInManager.refreshLivePortal()
                        }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .disabled(signInManager.isLoadingPortal)
                    .accessibilityLabel("Refresh live portal")
                }
            }
        }
        .task {
            await signInManager.restoreLivePortalIfNeeded()
        }
        .imnextNavigationBar()
    }

    @ViewBuilder
    private func accountRows(_ account: IMNEXTClientPortalAccount) -> some View {
        LabeledContent("Name", value: account.fullName)
        LabeledContent("Email", value: account.email)

        if !account.phone.isEmpty {
            LabeledContent("Phone", value: account.phone)
        }

        if !account.propertyAddress.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                Text("Home")
                    .font(.caption)
                    .foregroundStyle(Color.imnextSecondaryText)
                Text(account.propertyAddress)
            }
        }
    }

    private func floorPlanRow(_ floorPlan: IMNEXTClientFloorPlan) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(floorPlan.name)
                    .font(.headline)

                Spacer()

                if !floorPlan.propertyArea.isEmpty {
                    Text(floorPlan.propertyArea)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.brandOrange)
                }
            }

            if !floorPlan.notes.isEmpty {
                Text(floorPlan.notes)
                    .font(.subheadline)
                    .foregroundStyle(Color.imnextSecondaryText)
            }

            if !floorPlan.fileName.isEmpty {
                Label(floorPlan.fileName, systemImage: "doc.fill")
                    .font(.caption)
                    .foregroundStyle(Color.imnextSecondaryText)
            }
        }
        .padding(.vertical, 4)
    }

    private func deviceOrderRow(_ order: IMNEXTDeviceOrder) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(order.projectName)
                    .font(.headline)

                Spacer()

                Text(order.status.capitalized)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.imnextStatusGreen)
            }

            if !order.rooms.isEmpty {
                Text(order.rooms)
                    .font(.caption)
                    .foregroundStyle(Color.imnextSecondaryText)
            }

            Text(order.requestedDevices)
                .font(.subheadline)
                .foregroundStyle(Color.imnextSecondaryText)
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    NavigationStack {
        LivePortalView()
    }
}
