import Foundation

/// Keeps the last data read, so it is still shown without a connection.
/// Writes always need a connection.
actor CachedProfileService: ProfileService {
    private let source: any ProfileService
    private let directory: URL

    init(source: any ProfileService, directory: URL = URL.cachesDirectory.appending(path: "profile")) {
        self.source = source
        self.directory = directory
    }

    func profile(for user: User) async throws -> Profile {
        let file = directory.appending(path: "\(user.id).json")
        do {
            let profile = try await source.profile(for: user)
            write(try JSONEncoder().encode(profile), to: file)
            return profile
        } catch {
            guard let data = try? Data(contentsOf: file) else { throw error }
            return try JSONDecoder().decode(Profile.self, from: data)
        }
    }

    func avatar(for user: User) async throws -> Data? {
        let file = directory.appending(path: "\(user.id).jpg")
        do {
            let data = try await source.avatar(for: user)
            if let data { write(data, to: file) }
            return data
        } catch {
            guard let data = try? Data(contentsOf: file) else { throw error }
            return data
        }
    }

    func setAvatar(_ jpeg: Data, for user: User) async throws {
        try await source.setAvatar(jpeg, for: user)
        write(jpeg, to: directory.appending(path: "\(user.id).jpg"))
    }

    func clearCache() async {
        try? FileManager.default.removeItem(at: directory)
        await source.clearCache()
    }

    /// A cache that cannot be written only means no offline copy.
    private func write(_ data: Data, to file: URL) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? data.write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
}
