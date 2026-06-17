import Foundation

struct IMNEXTClientPortal: Decodable, Equatable {
    let account: IMNEXTClientPortalAccount
    let floorPlans: [IMNEXTClientFloorPlan]
    let deviceOrders: [IMNEXTDeviceOrder]
}

struct IMNEXTClientPortalAccount: Decodable, Equatable {
    let id: String
    let fullName: String
    let email: String
    let phone: String
    let propertyAddress: String
    let createdAt: String
    let updatedAt: String
}

struct IMNEXTClientFloorPlan: Decodable, Equatable, Identifiable {
    let id: String
    let name: String
    let propertyArea: String
    let notes: String
    let fileName: String
    let fileType: String
    let fileSize: Int
    let createdAt: String
    let downloadUrl: String
}

struct IMNEXTDeviceOrder: Decodable, Equatable, Identifiable {
    let id: String
    let projectName: String
    let rooms: String
    let requestedDevices: String
    let budgetRange: String
    let status: String
    let createdAt: String
    let updatedAt: String
}

struct IMNEXTMobileSignInResponse: Decodable {
    let sessionToken: String
    let portal: IMNEXTClientPortal
}

struct IMNEXTMobilePortalResponse: Decodable {
    let portal: IMNEXTClientPortal
}

final class IMNEXTMobileAPI {
    static let shared = IMNEXTMobileAPI()

    private let baseURL = URL(string: "https://imnext.us")!
    private let decoder = JSONDecoder()
    private let encoder = JSONEncoder()
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func signInWithApple(
        identityToken: String,
        nonce: String,
        fullName: String,
        email: String
    ) async throws -> IMNEXTMobileSignInResponse {
        let body = AppleSignInRequest(
            identityToken: identityToken,
            nonce: nonce,
            fullName: fullName,
            email: email
        )
        let request = try makeJSONRequest(path: "/api/mobile/apple-sign-in", method: "POST", body: body)

        return try await decodedResponse(IMNEXTMobileSignInResponse.self, for: request)
    }

    func loadPortal(sessionToken: String) async throws -> IMNEXTMobilePortalResponse {
        let request = try makeRequest(path: "/api/mobile/me", method: "GET", sessionToken: sessionToken)
        return try await decodedResponse(IMNEXTMobilePortalResponse.self, for: request)
    }

    func logout(sessionToken: String) async {
        guard let request = try? makeRequest(path: "/api/mobile/logout", method: "POST", sessionToken: sessionToken) else {
            return
        }

        _ = try? await session.data(for: request)
    }

    private func makeJSONRequest<Body: Encodable>(
        path: String,
        method: String,
        body: Body
    ) throws -> URLRequest {
        var request = try makeRequest(path: path, method: method)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try encoder.encode(body)
        return request
    }

    private func makeRequest(
        path: String,
        method: String,
        sessionToken: String? = nil
    ) throws -> URLRequest {
        guard let url = URL(string: path, relativeTo: baseURL)?.absoluteURL else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        if let sessionToken, !sessionToken.isEmpty {
            request.setValue("Bearer \(sessionToken)", forHTTPHeaderField: "Authorization")
        }

        return request
    }

    private func decodedResponse<Response: Decodable>(
        _ type: Response.Type,
        for request: URLRequest
    ) async throws -> Response {
        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            let serverError = try? decoder.decode(ServerError.self, from: data)
            throw APIError.server(serverError?.error ?? "IMNEXT server returned \(httpResponse.statusCode).")
        }

        return try decoder.decode(type, from: data)
    }
}

private struct AppleSignInRequest: Encodable {
    let identityToken: String
    let nonce: String
    let fullName: String
    let email: String
}

private struct ServerError: Decodable {
    let error: String
}

extension IMNEXTMobileAPI {
    enum APIError: LocalizedError {
        case invalidURL
        case invalidResponse
        case server(String)

        var errorDescription: String? {
            switch self {
            case .invalidURL:
                return "The IMNEXT server URL is invalid."
            case .invalidResponse:
                return "The IMNEXT server response was invalid."
            case .server(let message):
                return message
            }
        }
    }
}
