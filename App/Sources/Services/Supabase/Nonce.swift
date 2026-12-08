import CryptoKit
import Foundation

/// The provider receives the hash; Supabase receives the raw value and compares them.
struct Nonce {
    let raw: String
    var hashed: String {
        SHA256.hash(data: Data(raw.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    init(raw: String = UUID().uuidString + UUID().uuidString) {
        self.raw = raw
    }
}
