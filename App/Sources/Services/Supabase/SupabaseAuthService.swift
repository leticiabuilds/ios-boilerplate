import Foundation
import GoogleSignIn
import Supabase

struct SupabaseAuthService: AuthService {
    let client: SupabaseClient
    let googleClientID: String?

    struct NotConfigured: Error {}

    func currentUser() async -> User? {
        // The stored session, so the app also opens without a connection.
        client.auth.currentSession.map { User($0.user.id) }
    }

    func signIn(with provider: AuthProvider) async throws -> User {
        switch provider {
        case .apple: try await signInWithApple()
        case .google: try await signInWithGoogle()
        }
    }

    func signInAnonymously() async throws -> User {
        User(try await client.auth.signInAnonymously().user.id)
    }

    func signOut() async throws {
        GIDSignIn.sharedInstance.signOut()
        try await client.auth.signOut()
    }

    func deleteAccount() async throws {
        var body: [String: String] = [:]
        let providers = client.auth.currentUser?.appMetadata["providers"]?.arrayValue ?? []
        if providers.contains(where: { $0.stringValue == "apple" }) {
            // Apple codes expire in minutes, so ask for a fresh one to revoke access.
            body["appleAuthorizationCode"] = try await AppleAuthorizer()
                .authorize(hashedNonce: nil).authorizationCode
        }
        try await client.functions.invoke("delete-account", options: .init(body: body))
        // The account no longer exists: only the local session is left to remove.
        try? await client.auth.signOut(scope: .local)
        GIDSignIn.sharedInstance.signOut()
    }

    private func signInWithApple() async throws -> User {
        let nonce = Nonce()
        let credential = try await AppleAuthorizer().authorize(hashedNonce: nonce.hashed)
        let session = try await client.auth.signInWithIdToken(
            credentials: .init(provider: .apple, idToken: credential.idToken, nonce: nonce.raw))
        // Apple sends the name only on the first authorization.
        if let name = credential.fullName {
            _ = try? await client.from("profiles")
                .update(["display_name": name]).eq("id", value: session.user.id).execute()
        }
        return User(session.user.id)
    }

    @MainActor
    private func signInWithGoogle() async throws -> User {
        guard let googleClientID, let presenter = UIApplication.keyWindow?.rootViewController else {
            throw NotConfigured()
        }
        GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: googleClientID)
        let nonce = Nonce()
        let result: GIDSignInResult
        do {
            result = try await GIDSignIn.sharedInstance.signIn(
                withPresenting: presenter, hint: nil, additionalScopes: nil, nonce: nonce.hashed)
        } catch let error as GIDSignInError where error.code == .canceled {
            throw CancellationError()
        }
        guard let idToken = result.user.idToken?.tokenString else { throw NotConfigured() }
        let session = try await client.auth.signInWithIdToken(credentials: .init(
            provider: .google, idToken: idToken,
            accessToken: result.user.accessToken.tokenString, nonce: nonce.raw))
        return User(session.user.id)
    }
}

extension User {
    init(_ uuid: UUID) {
        self.init(id: uuid.uuidString.lowercased())
    }
}
