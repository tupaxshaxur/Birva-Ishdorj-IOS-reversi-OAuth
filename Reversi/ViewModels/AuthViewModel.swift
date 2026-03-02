import Foundation
import Combine

@MainActor
final class AuthViewModel: ObservableObject {
    // UI inputs
    @Published var login: String = ""
    @Published var pass: String = ""

    // UI state
    @Published var state: AuthState = .notAuthenticated
    @Published var isLoading: Bool = false
    @Published var errorMessage: String? = nil
    @Published var toast: String? = nil

    // data
    @Published var profile: UserInfoResponse? = nil
    @Published var secondsToExpiry: Int? = nil

    private let api = OAuthAPI()
    private let store = TokenStore()

    private var tokens: Tokens? = nil
    private var expiryTimer: AnyCancellable? = nil

    init() {
        if let saved = store.load() {
            tokens = saved
            Task { await restoreSession() }
        }
    }

    // MARK: - Actions

    func registerClient() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        toast = nil
        defer { isLoading = false }

        do {
            let res = try await api.registerClient()
            toast = "Client registered"
            errorMessage = "client_id: \(res.client_id)"
            state = .userRegistering
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func registerUser() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        toast = nil
        defer { isLoading = false }

        do {
            let res = try await api.registerUser(username: login, password: pass)
            toast = "User registered"
            errorMessage = "registered: \(res.user_id)"
            state = .authenticating
        } catch {
            let msg = error.localizedDescription
            errorMessage = msg
            // allow continue if already exists / rate limit
            if msg.contains("User already exists") || msg.contains("HTTP 429") || msg.contains("Too many requests") {
                state = .authenticating
            }
        }
    }

    func skipToLogin() {
        state = .authenticating
    }

    func login() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        toast = nil
        defer { isLoading = false }

        do {
            let pkce = PKCE.generate()
            let auth = try await api.authorize(username: login, password: pass, pkce: pkce)
            let t = try await api.tokenAuthorizationCode(code: auth.authorization_code, verifier: pkce.verifier)

            let newTokens = Tokens(accessToken: t.access_token, refreshToken: t.refresh_token)
            saveTokens(newTokens)

            toast = "Logged in"
            try await loadProfileWithAutoRefresh()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func logout() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        toast = nil
        defer { isLoading = false }

        if let t = tokens {
            do { try await api.revoke(token: t.refreshToken) } catch { /* ok */ }
        }

        store.clear()
        tokens = nil
        profile = nil
        secondsToExpiry = nil
        expiryTimer?.cancel()
        state = .notAuthenticated
        toast = "Logged out"
    }

    // MARK: - Session restore + 401 refresh

    private func restoreSession() async {
        do {
            try await loadProfileWithAutoRefresh()
            toast = "Session restored"
        } catch {
            store.clear()
            tokens = nil
            state = .notAuthenticated
            errorMessage = "Сессия истекла, войди заново."
        }
    }

    private func loadProfileWithAutoRefresh() async throws {
        guard let t = tokens else { throw APIError.http(401, "No tokens") }

        do {
            let me = try await api.userinfo(accessToken: t.accessToken)
            profile = me
            state = .authenticated(username: me.preferred_username)
            startExpiryTimer(accessToken: t.accessToken)
        } catch let e as APIError {
            if case .http(let code, _) = e, code == 401 {
                // refresh + retry
                let refreshed = try await api.tokenRefresh(refreshToken: t.refreshToken)
                let newTokens = Tokens(accessToken: refreshed.access_token, refreshToken: refreshed.refresh_token)
                saveTokens(newTokens)

                toast = "Token refreshed"
                let me = try await api.userinfo(accessToken: newTokens.accessToken)
                profile = me
                state = .authenticated(username: me.preferred_username)
                startExpiryTimer(accessToken: newTokens.accessToken)
                return
            }
            throw e
        }
    }

    private func saveTokens(_ t: Tokens) {
        tokens = t
        store.save(t)
        startExpiryTimer(accessToken: t.accessToken)
    }

    // MARK: - JWT exp countdown

    private func startExpiryTimer(accessToken: String) {
        expiryTimer?.cancel()
        updateExpiry(accessToken: accessToken)
        expiryTimer = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.updateExpiry(accessToken: accessToken)
            }
    }

    private func updateExpiry(accessToken: String) {
        guard let exp = JWT.expUnix(accessToken: accessToken) else {
            secondsToExpiry = nil
            return
        }
        let now = Date().timeIntervalSince1970
        secondsToExpiry = max(0, Int(exp - now))
    }
}
