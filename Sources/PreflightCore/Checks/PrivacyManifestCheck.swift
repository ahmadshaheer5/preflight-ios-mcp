import Foundation

/// Owner: Member 1. Finds problems with the app's privacy manifest (PrivacyInfo.xcprivacy).
///
/// One rule works already, as an example. Add the others from `notCheckedYet`,
/// and turn on the matching tests in PrivacyManifestCheckTests.swift.
public enum PrivacyManifestCheck: PreflightCheck {
    public static let name = "privacy_manifest"

    public static let notCheckedYet = [
        "manifest file cannot be read",
        "restricted API used but not declared in the manifest",
    ]

    public static func run(on project: ProjectInfo) -> [Finding] {
        var findings: [Finding] = []

        if project.privacyManifests.isEmpty {
            findings.append(Finding(
                severity: .warning,
                check: name,
                file: "PrivacyInfo.xcprivacy",
                problem: "The app has no privacy manifest",
                fix: "In Xcode choose File > New > File, pick App Privacy, and add it to the app target"
            ))
        }

        // TODO: Unreadable manifest (error).
        // Read it with project.data(of: path), then
        // try? PropertyListDecoder().decode([String: SettingValue].self, from: data)

        // TODO: Restricted API not declared (error, also when there is no manifest at all).
        // 1. For each group in `restrictedAPIs`, call project.firstUse(of: group.words).
        // 2. In the manifest, NSPrivacyAccessedAPITypes is a list of dictionaries. Each has
        //    NSPrivacyAccessedAPIType (the category) and NSPrivacyAccessedAPITypeReasons.
        // 3. Report every category that is used but has no entry, or an entry with no reasons.

        return findings
    }

    /// APIs that Apple only allows with a declared reason. This is a starting list:
    /// compare it with Apple's page "Describing use of required reason API".
    static let restrictedAPIs: [(category: String, words: [String])] = [
        ("NSPrivacyAccessedAPICategoryUserDefaults", ["UserDefaults", "@AppStorage", "NSUserDefaults"]),
        ("NSPrivacyAccessedAPICategoryFileTimestamp", ["creationDate", "modificationDate", "contentModificationDateKey"]),
        ("NSPrivacyAccessedAPICategorySystemBootTime", ["systemUptime", "mach_absolute_time"]),
        ("NSPrivacyAccessedAPICategoryDiskSpace", ["volumeAvailableCapacity", "systemFreeSize", "systemSize"]),
        ("NSPrivacyAccessedAPICategoryActiveKeyboards", ["activeInputModes"]),
    ]
}
