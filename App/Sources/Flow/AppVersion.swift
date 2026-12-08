/// Dotted versions compared number by number, so that 1.10 is newer than 1.9.
enum AppVersion {
    static func isOlder(_ version: String, than minimum: String) -> Bool {
        let left = version.split(separator: ".").map { Int($0) ?? 0 }
        let right = minimum.split(separator: ".").map { Int($0) ?? 0 }
        for index in 0..<max(left.count, right.count) {
            let a = index < left.count ? left[index] : 0
            let b = index < right.count ? right[index] : 0
            if a != b { return a < b }
        }
        return false
    }
}
