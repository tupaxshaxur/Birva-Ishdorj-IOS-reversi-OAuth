import Foundation

enum AuthState: Equatable {
    case notAuthenticated
    case userRegistering
    case authenticating
    case authenticated(username: String)
}
