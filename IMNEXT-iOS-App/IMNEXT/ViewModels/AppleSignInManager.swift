import AuthenticationServices
import CryptoKit
import Foundation
import Security

struct AppleSignInProfile: Equatable {
    static let localDevelopmentIdentifier = "imnext.local-development.apple-sign-in"

    var userIdentifier: String
    var fullName: String
    var email: String

    static let empty = AppleSignInProfile(userIdentifier: "", fullName: "", email: "")

    var isSignedIn: Bool {
        !userIdentifier.isEmpty
    }

    var displayName: String {
        fullName.isEmpty ? "Apple ID" : fullName
    }

    var displayEmail: String {
        email.isEmpty ? "Not shared" : email
    }

    var isLocalDevelopmentAccount: Bool {
        userIdentifier == Self.localDevelopmentIdentifier
    }
}

@MainActor
final class AppleSignInManager: ObservableObject {
    @Published private(set) var profile: AppleSignInProfile
    @Published private(set) var portal: IMNEXTClientPortal?
    @Published private(set) var isLoadingPortal = false
    @Published var errorMessage: String?

    private let defaults: UserDefaults
    private let api: IMNEXTMobileAPI
    private let sessionStore: IMNEXTSessionStore
    private var currentNonce: String?

    private enum Keys {
        static let userIdentifier = "appleSignInUserIdentifier"
        static let fullName = "appleSignInFullName"
        static let email = "appleSignInEmail"
    }

    init(
        defaults: UserDefaults = .standard,
        api: IMNEXTMobileAPI = .shared,
        sessionStore: IMNEXTSessionStore = .shared
    ) {
        self.defaults = defaults
        self.api = api
        self.sessionStore = sessionStore
        self.profile = AppleSignInManager.loadProfile(from: defaults)
    }

    var isSignedIn: Bool {
        profile.isSignedIn
    }

    var hasLivePortalSession: Bool {
        sessionStore.loadSessionToken() != nil
    }

    func prepare(_ request: ASAuthorizationAppleIDRequest) {
        let nonce = Self.randomNonceString()
        currentNonce = nonce
        request.requestedScopes = [.fullName, .email]
        request.nonce = Self.sha256(nonce)
    }

    func complete(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let authorization):
            Task {
                await saveAndConnect(authorization)
            }
        case .failure(let error):
            if let authorizationError = error as? ASAuthorizationError,
               authorizationError.code == .canceled {
                return
            }

            errorMessage = Self.message(for: error)
        }
    }

    func restoreLivePortalIfNeeded() async {
        guard portal == nil, hasLivePortalSession else {
            return
        }

        await refreshLivePortal()
    }

    func refreshLivePortal() async {
        guard let token = sessionStore.loadSessionToken() else {
            return
        }

        isLoadingPortal = true
        defer { isLoadingPortal = false }

        do {
            let response = try await api.loadPortal(sessionToken: token)
            portal = response.portal
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func refreshCredentialState() {
        let userIdentifier = profile.userIdentifier

        guard !userIdentifier.isEmpty, !profile.isLocalDevelopmentAccount else {
            return
        }

        ASAuthorizationAppleIDProvider().getCredentialState(forUserID: userIdentifier) { [weak self] state, _ in
            guard let self else {
                return
            }

            Task { @MainActor in
                switch state {
                case .revoked, .notFound:
                    self.signOut()
                default:
                    break
                }
            }
        }
    }

    func signOut() {
        let token = sessionStore.loadSessionToken()
        sessionStore.clearSessionToken()
        portal = nil
        save(.empty)

        if let token {
            Task {
                await api.logout(sessionToken: token)
            }
        }
    }

#if DEBUG
    func continueWithLocalDevelopmentAccount() {
        sessionStore.clearSessionToken()
        portal = nil
        save(
            AppleSignInProfile(
                userIdentifier: AppleSignInProfile.localDevelopmentIdentifier,
                fullName: "Local Developer",
                email: "Simulator only"
            )
        )
    }
#endif

    private func saveAndConnect(_ authorization: ASAuthorization) async {
        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else {
            errorMessage = "Apple ID sign up failed. Try again."
            return
        }

        let updatedProfile = profile(from: credential)
        save(updatedProfile)

        guard let identityTokenData = credential.identityToken,
              let identityToken = String(data: identityTokenData, encoding: .utf8) else {
            errorMessage = "Apple did not return a sign-in token. Try again."
            return
        }

        guard let nonce = currentNonce else {
            errorMessage = "Apple sign-in could not verify this request. Try again."
            return
        }

        isLoadingPortal = true
        defer {
            isLoadingPortal = false
            currentNonce = nil
        }

        do {
            let response = try await api.signInWithApple(
                identityToken: identityToken,
                nonce: nonce,
                fullName: updatedProfile.fullName,
                email: updatedProfile.email
            )
            try sessionStore.saveSessionToken(response.sessionToken)
            portal = response.portal
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func profile(from credential: ASAuthorizationAppleIDCredential) -> AppleSignInProfile {
        let previousProfile = credential.user == profile.userIdentifier ? profile : .empty
        let fullName = AppleSignInManager.fullName(from: credential.fullName)

        return AppleSignInProfile(
            userIdentifier: credential.user,
            fullName: fullName.isEmpty ? previousProfile.fullName : fullName,
            email: credential.email ?? previousProfile.email
        )
    }

    private func save(_ newProfile: AppleSignInProfile) {
        profile = newProfile
        errorMessage = nil

        defaults.set(newProfile.userIdentifier, forKey: Keys.userIdentifier)
        defaults.set(newProfile.fullName, forKey: Keys.fullName)
        defaults.set(newProfile.email, forKey: Keys.email)
    }

    private static func loadProfile(from defaults: UserDefaults) -> AppleSignInProfile {
        AppleSignInProfile(
            userIdentifier: defaults.string(forKey: Keys.userIdentifier) ?? "",
            fullName: defaults.string(forKey: Keys.fullName) ?? "",
            email: defaults.string(forKey: Keys.email) ?? ""
        )
    }

    private static func fullName(from components: PersonNameComponents?) -> String {
        guard let components else {
            return ""
        }

        return PersonNameComponentsFormatter.localizedString(from: components, style: .medium)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func randomNonceString(length: Int = 32) -> String {
        precondition(length > 0)

        let charset = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        var randomBytes = [UInt8](repeating: 0, count: length)
        let status = SecRandomCopyBytes(kSecRandomDefault, randomBytes.count, &randomBytes)

        if status != errSecSuccess {
            return UUID().uuidString.replacingOccurrences(of: "-", with: "")
        }

        for byte in randomBytes {
            result.append(charset[Int(byte) % charset.count])
        }

        return result
    }

    private static func sha256(_ input: String) -> String {
        let inputData = Data(input.utf8)
        let hashedData = SHA256.hash(data: inputData)

        return hashedData.map { String(format: "%02x", $0) }.joined()
    }

    private static func message(for error: Error) -> String {
        guard let authorizationError = error as? ASAuthorizationError else {
            return "Apple ID sign up could not finish. Try again."
        }

        switch authorizationError.code {
        case .unknown:
            return "Apple ID sign up could not finish in this simulator build."
        case .canceled:
            return "Apple ID sign up was canceled."
        case .invalidResponse:
            return "Apple ID returned an invalid response. Try again."
        case .notHandled:
            return "Apple ID sign up was not handled. Try again."
        case .failed:
            return "Apple ID sign up failed. Try again."
        case .notInteractive:
            return "Apple ID sign up needs an interactive device session."
        case .matchedExcludedCredential:
            return "This Apple ID credential is already excluded."
        case .credentialImport:
            return "Apple ID credential import failed. Try again."
        case .credentialExport:
            return "Apple ID credential export failed. Try again."
        case .preferSignInWithApple:
            return "Use Sign in with Apple for this account."
        case .deviceNotConfiguredForPasskeyCreation:
            return "This device is not configured for passkey creation."
        @unknown default:
            return "Apple ID sign up could not finish. Try again."
        }
    }
}
