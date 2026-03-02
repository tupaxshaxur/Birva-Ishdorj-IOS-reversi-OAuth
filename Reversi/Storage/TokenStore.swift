import Foundation

struct Tokens: Equatable {
    let accessToken: String
    let refreshToken: String
}

final class TokenStore {
    private let kc = KeychainService()
    private let accessKey = "reversi.access_token"
    private let refreshKey = "reversi.refresh_token"

    func load() -> Tokens? {
        do {
            guard let a = try kc.read(accessKey),
                  let r = try kc.read(refreshKey) else { return nil }
            return Tokens(accessToken: a, refreshToken: r)
        } catch {
            return nil
        }
    }

    func save(_ t: Tokens) {
        do {
            try kc.save(t.accessToken, for: accessKey)
            try kc.save(t.refreshToken, for: refreshKey)
        } catch { }
    }

    func clear() {
        do {
            try kc.delete(accessKey)
            try kc.delete(refreshKey)
        } catch { }
    }
}
