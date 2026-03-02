import Foundation

enum JWT {
    static func expUnix(accessToken: String) -> TimeInterval? {
        let parts = accessToken.split(separator: ".")
        guard parts.count >= 2 else { return nil }

        let payloadPart = String(parts[1])
        guard let data = base64URLDecode(payloadPart),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let exp = obj["exp"] as? Double else {
            return nil
        }
        return exp
    }

    private static func base64URLDecode(_ input: String) -> Data? {
        var s = input
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")

        let rem = s.count % 4
        if rem != 0 {
            s += String(repeating: "=", count: 4 - rem)
        }
        return Data(base64Encoded: s)
    }
}
