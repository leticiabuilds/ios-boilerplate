import Foundation
import Supabase

/// Keeps the push token linked to the signed-in account.
protocol DeviceService: Sendable {
    func register(token: String) async throws
    func unregister(token: String) async throws
}

struct DemoDeviceService: DeviceService {
    func register(token: String) {}
    func unregister(token: String) {}
}

struct SupabaseDeviceService: DeviceService {
    let client: SupabaseClient

    func register(token: String) async throws {
        // Debug builds receive pushes from Apple's sandbox; TestFlight and App Store from production.
        #if DEBUG
        let environment = "sandbox"
        #else
        let environment = "production"
        #endif
        try await client.rpc("register_device",
                             params: ["device_token": token, "device_environment": environment]).execute()
    }

    func unregister(token: String) async throws {
        try await client.from("devices").delete().eq("token", value: token).execute()
    }
}
