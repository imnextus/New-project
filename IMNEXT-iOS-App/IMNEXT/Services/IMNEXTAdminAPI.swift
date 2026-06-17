import Foundation

struct IMNEXTAdminUser: Decodable, Equatable {
    let id: String
    let email: String
    let name: String?
    let role: String
}

struct IMNEXTAdminLoginResponse: Decodable {
    let token: String
    let user: IMNEXTAdminUser
}

struct IMNEXTAdminSnapshot: Equatable {
    var leads: [IMNEXTAdminLead] = []
    var clients: [IMNEXTAdminClient] = []
    var jobs: [IMNEXTAdminJob] = []
    var devices: [IMNEXTAdminDevice] = []
    var notes: [IMNEXTAdminJobNote] = []
    var businessAccounts: [IMNEXTBusinessAccount] = []
}

struct IMNEXTAdminLead: Decodable, Identifiable, Equatable {
    let id: String
    let firstName: String?
    let lastName: String?
    let email: String?
    let phone: String?
    let serviceInterest: String?
    let message: String?
    let status: String
    let createdAt: String

    var displayName: String {
        let name = [firstName, lastName].compactMap { $0 }.joined(separator: " ")
        return name.isEmpty ? "New Lead" : name
    }

    var contactLine: String {
        [email, phone].compactMap { $0 }.joined(separator: "  ")
    }
}

struct IMNEXTAdminClient: Decodable, Identifiable, Equatable {
    let id: String
    let firstName: String?
    let lastName: String?
    let email: String?
    let phone: String?
    let companyName: String?
    let status: String

    var displayName: String {
        let name = [firstName, lastName].compactMap { $0 }.joined(separator: " ")

        if !name.isEmpty {
            return name
        }

        return companyName ?? email ?? "Client"
    }
}

struct IMNEXTAdminJob: Decodable, Identifiable, Equatable {
    let id: String
    let title: String
    let status: String
    let summary: String?
    let scheduledFor: String?
    let client: IMNEXTAdminClient?
}

struct IMNEXTAdminDevice: Decodable, Identifiable, Equatable {
    let id: String
    let name: String
    let type: String
    let manufacturer: String?
    let model: String?
    let serialNumber: String?
    let client: IMNEXTAdminClient?
    let job: IMNEXTAdminJob?
}

struct IMNEXTAdminJobNote: Decodable, Identifiable, Equatable {
    let id: String
    let body: String
    let createdAt: String
    let job: IMNEXTAdminJob?
    let client: IMNEXTAdminClient?
    let author: IMNEXTAdminUser?
}

struct IMNEXTBusinessAccount: Decodable, Identifiable, Equatable {
    let id: String
    let name: String
    let category: String
    let provider: String
    let accountIdentifier: String?
    let loginUrl: String?
    let status: String
}

final class IMNEXTAdminAPI {
    static let shared = IMNEXTAdminAPI()

    private let baseURL: URL
    private let decoder = JSONDecoder()
    private let encoder = JSONEncoder()
    private let session: URLSession

    init(
        baseURL: URL = URL(string: "http://127.0.0.1:3000")!,
        session: URLSession = .shared
    ) {
        self.baseURL = baseURL
        self.session = session
    }

    func login(email: String, password: String) async throws -> IMNEXTAdminLoginResponse {
        let body = AdminLoginRequest(email: email, password: password)
        let request = try makeJSONRequest(path: "/auth/login", method: "POST", body: body)
        return try await decodedResponse(IMNEXTAdminLoginResponse.self, for: request)
    }

    func loadSnapshot(token: String) async throws -> IMNEXTAdminSnapshot {
        async let leads: LeadsResponse = decodedResponse(
            LeadsResponse.self,
            for: makeRequest(path: "/api/leads", method: "GET", token: token)
        )
        async let clients: ClientsResponse = decodedResponse(
            ClientsResponse.self,
            for: makeRequest(path: "/api/clients", method: "GET", token: token)
        )
        async let jobs: JobsResponse = decodedResponse(
            JobsResponse.self,
            for: makeRequest(path: "/api/jobs", method: "GET", token: token)
        )
        async let devices: DevicesResponse = decodedResponse(
            DevicesResponse.self,
            for: makeRequest(path: "/api/devices", method: "GET", token: token)
        )
        async let notes: NotesResponse = decodedResponse(
            NotesResponse.self,
            for: makeRequest(path: "/api/job-notes", method: "GET", token: token)
        )
        async let accounts: BusinessAccountsResponse = decodedResponse(
            BusinessAccountsResponse.self,
            for: makeRequest(path: "/api/business-accounts", method: "GET", token: token)
        )

        return IMNEXTAdminSnapshot(
            leads: try await leads.leads,
            clients: try await clients.clients,
            jobs: try await jobs.jobs,
            devices: try await devices.devices,
            notes: try await notes.notes,
            businessAccounts: try await accounts.businessAccounts
        )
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
        token: String? = nil
    ) throws -> URLRequest {
        guard let url = URL(string: path, relativeTo: baseURL)?.absoluteURL else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        if let token, !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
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

private struct AdminLoginRequest: Encodable {
    let email: String
    let password: String
}

private struct LeadsResponse: Decodable {
    let leads: [IMNEXTAdminLead]
}

private struct ClientsResponse: Decodable {
    let clients: [IMNEXTAdminClient]
}

private struct JobsResponse: Decodable {
    let jobs: [IMNEXTAdminJob]
}

private struct DevicesResponse: Decodable {
    let devices: [IMNEXTAdminDevice]
}

private struct NotesResponse: Decodable {
    let notes: [IMNEXTAdminJobNote]
}

private struct BusinessAccountsResponse: Decodable {
    let businessAccounts: [IMNEXTBusinessAccount]
}

private struct ServerError: Decodable {
    let error: String
}

extension IMNEXTAdminAPI {
    enum APIError: LocalizedError {
        case invalidURL
        case invalidResponse
        case server(String)

        var errorDescription: String? {
            switch self {
            case .invalidURL:
                return "The IMNEXT admin server URL is invalid."
            case .invalidResponse:
                return "The IMNEXT admin server response was invalid."
            case .server(let message):
                return message
            }
        }
    }
}
