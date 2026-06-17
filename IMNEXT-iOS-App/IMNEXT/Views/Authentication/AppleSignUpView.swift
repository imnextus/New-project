import AuthenticationServices
import SwiftUI

struct AppleSignUpView: View {
    @ObservedObject var signInManager: AppleSignInManager
    @AppStorage(IMNEXTScreenMode.storageKey) private var screenModeRawValue = IMNEXTScreenMode.daytime.rawValue

    private var screenMode: IMNEXTScreenMode {
        IMNEXTScreenMode(rawValue: screenModeRawValue) ?? .daytime
    }

    private var buttonStyle: SignInWithAppleButton.Style {
        screenMode == .daytime ? .black : .white
    }

    var body: some View {
        NavigationStack {
            ZStack {
                IMNEXTAppBackground()
                    .ignoresSafeArea()

                VStack(spacing: 28) {
                    Spacer()

                    VStack(spacing: 14) {
                        Image(systemName: "sparkles.square.filled.on.square")
                            .font(.system(size: 54, weight: .semibold))
                            .foregroundStyle(Color.imnextPrimaryText)

                        Text("IMNEXT")
                            .font(.largeTitle.bold())
                            .foregroundStyle(Color.imnextPrimaryText)

                        Text("Your dashboard, tasks, goals, and journal in one place.")
                            .font(.body)
                            .foregroundStyle(Color.imnextSecondaryText)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }

                    VStack(spacing: 12) {
                        SignInWithAppleButton(.signUp) { request in
                            signInManager.prepare(request)
                        } onCompletion: { result in
                            signInManager.complete(result)
                        }
                        .signInWithAppleButtonStyle(buttonStyle)
                        .frame(height: 54)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .accessibilityLabel("Sign up with Apple ID")

#if DEBUG
                        Button {
                            signInManager.continueWithLocalDevelopmentAccount()
                        } label: {
                            Label("Continue Locally", systemImage: "iphone")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                        .tint(Color.imnextPrimaryText)
#endif

                        if let errorMessage = signInManager.errorMessage {
                            VStack(spacing: 12) {
                                Text(errorMessage)
                                    .font(.callout)
                                    .foregroundStyle(.red)
                                    .multilineTextAlignment(.center)
                            }
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.imnextCardBackground, in: RoundedRectangle(cornerRadius: 16))
                            .overlay {
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(Color.imnextBorder.opacity(0.55), lineWidth: 1)
                            }
                        }
                    }

                    Spacer()
                }
                .padding(24)
            }
            .navigationTitle("Sign Up")
            .navigationBarTitleDisplayMode(.inline)
            .imnextNavigationBar()
        }
    }
}

#Preview {
    AppleSignUpView(signInManager: AppleSignInManager())
}
