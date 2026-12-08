import Foundation
import Supabase

struct SupabaseProfileService: ProfileService {
    let client: SupabaseClient

    private struct AvatarRow: Decodable {
        let avatar_path: String?
    }

    func profile(for user: User) async throws -> Profile {
        try await client.from("profiles")
            .select("display_name").eq("id", value: user.id).single()
            .execute().value
    }

    func avatar(for user: User) async throws -> Data? {
        let row: AvatarRow = try await client.from("profiles")
            .select("avatar_path").eq("id", value: user.id).single()
            .execute().value
        guard let path = row.avatar_path else { return nil }
        return try await client.storage.from("avatars").download(path: path)
    }

    func setAvatar(_ jpeg: Data, for user: User) async throws {
        let path = "\(user.id)/avatar.jpg"
        try await client.storage.from("avatars")
            .upload(path, data: jpeg, options: .init(contentType: "image/jpeg", upsert: true))
        try await client.from("profiles")
            .update(["avatar_path": path]).eq("id", value: user.id).execute()
    }

    func clearCache() async {}
}
