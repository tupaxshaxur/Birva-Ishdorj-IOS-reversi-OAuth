import Foundation

enum APIError: Error, LocalizedError, Equatable {
    case http(Int, String)
    case decode
    case network(String)

    var errorDescription: String? {
        switch self {
        case .http(let code, let body):
            // user-friendly mapping
            if code == 400 { return "400: Неверные данные. \(body)" }
            if code == 401 { return "401: Не авторизован." }
            if code == 429 { return "429: Слишком много запросов. Подожди немного." }
            return "HTTP \(code): \(body)"
        case .decode:
            return "Ошибка чтения ответа сервера"
        case .network(let msg):
            return "Проблема сети: \(msg)"
        }
    }
}

struct ClientRegistrationResponse: Decodable {
    let client_id: String
    let client_type: String
    let redirect_uris: [String]
}

struct RegisterUserResponse: Decodable {
    let user_id: String
    let status: String
}

struct AuthorizeResponse: Decodable {
    let authorization_code: String
    let expires_in: Int
    let scope: String?
    let redirect_uri: String?
}

struct TokenResponse: Decodable {
    let access_token: String
    let refresh_token: String
    let token_type: String
    let expires_in: Int
    let scope: String?
    let id_token: String?
}

struct UserInfoResponse: Decodable {
    let sub: String
    let name: String
    let preferred_username: String
    let updated_at: Double?
}

final class OAuthAPI {
    private let session: URLSession = .shared

    func registerClient() async throws -> ClientRegistrationResponse {
        try await requestJSON(
            path: "client-registration",
            method: "POST",
            body: [
                "client_name": "ios-client",
                "redirect_uris": [Config.redirectURI]
            ]
        )
    }

    func registerUser(username: String, password: String) async throws -> RegisterUserResponse {
        try await requestJSON(
            path: "user/register",
            method: "POST",
            body: ["username": username, "password": password]
        )
    }

    func authorize(username: String, password: String, pkce: PKCE) async throws -> AuthorizeResponse {
        try await requestJSON(
            path: "oauth/authorize",
            method: "POST",
            body: [
                "response_type": "code",
                "client_id": Config.clientID,
                "redirect_uri": Config.redirectURI,
                "scope": Config.scope,
                "username": username,
                "password": password,
                "code_challenge": pkce.challenge,
                "code_challenge_method": pkce.method
            ]
        )
    }

    func tokenAuthorizationCode(code: String, verifier: String) async throws -> TokenResponse {
        try await requestJSON(
            path: "oauth/token",
            method: "POST",
            body: [
                "grant_type": "authorization_code",
                "client_id": Config.clientID,
                "code": code,
                "redirect_uri": Config.redirectURI,
                "code_verifier": verifier
            ]
        )
    }

    func tokenRefresh(refreshToken: String) async throws -> TokenResponse {
        try await requestJSON(
            path: "oauth/token",
            method: "POST",
            body: [
                "grant_type": "refresh_token",
                "client_id": Config.clientID,
                "refresh_token": refreshToken
            ]
        )
    }

    func revoke(token: String) async throws {
        _ = try await requestData(
            path: "oauth/revoke",
            method: "POST",
            body: ["token": token]
        )
    }

    func userinfo(accessToken: String) async throws -> UserInfoResponse {
        var headers: [String: String] = [:]
        headers["Authorization"] = "Bearer \(accessToken)"
        return try await requestJSON(path: "userinfo", method: "GET", headers: headers, body: nil)
    }

    // MARK: - Core

    private func requestJSON<T: Decodable>(
        path: String,
        method: String,
        headers: [String: String] = [:],
        body: [String: Any]?
    ) async throws -> T {
        let data = try await requestData(path: path, method: method, headers: headers, body: body)
        guard let decoded = try? JSONDecoder().decode(T.self, from: data) else { throw APIError.decode }
        return decoded
    }

    private func requestData(
        path: String,
        method: String,
        headers: [String: String] = [:],
        body: [String: Any]?
    ) async throws -> Data {
        let url = Config.baseURL.appendingPathComponent(path)
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        for (k, v) in headers { req.setValue(v, forHTTPHeaderField: k) }
        if let body {
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
        }

        do {
            let (data, resp) = try await session.data(for: req)
            let status = (resp as? HTTPURLResponse)?.statusCode ?? -1
            if (200...299).contains(status) { return data }
            let text = String(data: data, encoding: .utf8) ?? ""
            throw APIError.http(status, text)
        } catch let e as APIError {
            throw e
        } catch {
            throw APIError.network(error.localizedDescription)
        }
    }
}
