import SwiftUI

struct ProfileView: View {
    @ObservedObject var auth: AuthViewModel

    var body: some View {
        VStack(spacing: 14) {
            Text("Profile").font(.title.bold())

            if let toast = auth.toast {
                Text(toast).font(.footnote).foregroundStyle(.green)
            }
            if auth.isLoading { ProgressView() }
            if let e = auth.errorMessage {
                Text(e).foregroundStyle(.red).multilineTextAlignment(.center).font(.footnote)
            }

            if let p = auth.profile {
                VStack(alignment: .leading, spacing: 8) {
                    Text("preferred_username: \(p.preferred_username)")
                    Text("name: \(p.name)")
                    Text("sub: \(p.sub)")
                    if let s = auth.secondsToExpiry {
                        Text("истекает через: \(format(s))")
                            .font(.headline)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(.thinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            Button("Refresh /userinfo") {
                Task { await auth.login() } // быстрый демо-перелогин (не обязателен)
            }
            .buttonStyle(.bordered)

            Button("Logout") {
                Task { await auth.logout() }
            }
            .buttonStyle(.borderedProminent)

            Spacer()
        }
        .padding()
    }

    private func format(_ seconds: Int) -> String {
        let h = seconds / 3600
        let m = (seconds % 3600) / 60
        let s = seconds % 60
        if h > 0 { return "\(h)ч \(m)м \(s)с" }
        if m > 0 { return "\(m)м \(s)с" }
        return "\(s)с"
    }
}
