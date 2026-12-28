import Foundation

/// Reads the app target and its Release build settings from project.pbxproj.
struct XcodeProject {
    var targetName: String
    var buildSettings: [String: String]
    var otherAppTargets: [String]
    var usesConfigFile: Bool

    /// Returns nil when the data is not a readable project or has no app target.
    init?(pbxproj data: Data) {
        guard
            let root = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
            let objects = root["objects"] as? [String: Any]
        else { return nil }

        func object(_ id: Any?) -> [String: Any]? {
            (id as? String).flatMap { objects[$0] as? [String: Any] }
        }
        func releaseConfiguration(of owner: [String: Any]?) -> [String: Any]? {
            let list = object(owner?["buildConfigurationList"])
            let configurations = (list?["buildConfigurations"] as? [String] ?? []).compactMap { object($0) }
            return configurations.first { $0["name"] as? String == "Release" } ?? configurations.first
        }

        // Use the order in the project, so the main app normally comes first.
        let project = object(root["rootObject"])
        let apps = (project?["targets"] as? [String] ?? []).compactMap { object($0) }
            .filter { $0["productType"] as? String == "com.apple.product-type.application" }
        guard let app = apps.first else { return nil }

        // Target settings override project settings.
        let configurations = [releaseConfiguration(of: project), releaseConfiguration(of: app)]
        var merged: [String: String] = [:]
        for case let settings as [String: Any] in configurations.map({ $0?["buildSettings"] }) {
            for (key, value) in settings {
                if let text = value as? String { merged[key] = text }
                if let list = value as? [String] { merged[key] = list.joined(separator: " ") }
            }
        }
        targetName = app["name"] as? String ?? "App"
        merged["TARGET_NAME"] = targetName
        buildSettings = merged
        otherAppTargets = apps.dropFirst().compactMap { $0["name"] as? String }
        usesConfigFile = configurations.contains { $0?["baseConfigurationReference"] != nil }
    }

    /// Replaces variables such as $(MARKETING_VERSION) with their values.
    /// A variable without a known value is left as it is.
    static func resolve(_ text: String, with settings: [String: String]) -> String {
        var result = text
        for _ in 0..<5 {  // a value can contain another variable
            let before = result
            for (key, value) in settings where value != "$(\(key))" {
                result = result.replacingOccurrences(of: "$(\(key))", with: value)
                result = result.replacingOccurrences(of: "${\(key)}", with: value)
                result = result.replacingOccurrences(
                    of: "$(\(key):rfc1034identifier)",
                    with: String(value.map { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == ".") ? $0 : "-" }))
            }
            if result == before { break }
        }
        return result
    }
}
