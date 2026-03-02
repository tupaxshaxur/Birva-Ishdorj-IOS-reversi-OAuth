import SwiftUI

struct GameView: View {
    @StateObject private var auth = AuthViewModel()

    var body: some View {
        Group {
            switch auth.state {
            case .authenticated:
                ProfileView(auth: auth)
            default:
                authView
            }
        }
    }

    private var authView: some View {
        VStack(spacing: 14) {
            Text("OAuth Login").font(.title.bold())

            if let toast = auth.toast {
                Text(toast).font(.footnote).foregroundStyle(.green)
            }
            if auth.isLoading { ProgressView() }
            if let e = auth.errorMessage {
                Text(e).foregroundStyle(.red).multilineTextAlignment(.center).font(.footnote)
            }

            TextField("Username", text: $auth.login)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textFieldStyle(.roundedBorder)

            SecureField("Password", text: $auth.pass)
                .textFieldStyle(.roundedBorder)

            Button("Skip to Login") { auth.skipToLogin() }
                .buttonStyle(.bordered)

            switch auth.state {
            case .notAuthenticated:
                Button("1) Register client") { Task { await auth.registerClient() } }
                    .buttonStyle(.borderedProminent)

            case .userRegistering:
                Button("2) Register user") { Task { await auth.registerUser() } }
                    .buttonStyle(.borderedProminent)

            case .authenticating:
                Button("3) Login") { Task { await auth.login() } }
                    .buttonStyle(.borderedProminent)

            case .authenticated:
                EmptyView()
            }

            Spacer()
        }
        .padding()
    }
}
