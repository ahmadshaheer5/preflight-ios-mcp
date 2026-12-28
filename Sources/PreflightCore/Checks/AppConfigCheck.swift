import Foundation

/// Owner: Member 2. Finds problems with the app's icon, version, bundle ID and settings.
///
/// One rule works already, as an example. Add the others from `notCheckedYet`,
/// and turn on the matching tests in AppConfigCheckTests.swift.
public enum AppConfigCheck: PreflightCheck {
    public static let name = "app_config"

    public static let notCheckedYet = [
        "version and build number",
        "placeholder bundle ID",
        "app icon",
        "network security",
        "leftover text",
    ]

    public static func run(on project: ProjectInfo) -> [Finding] {
        var findings: [Finding] = []

        let encryptionKey = "ITSAppUsesNonExemptEncryption"
        if project.settings[encryptionKey] == nil {
            findings.append(Finding(
                severity: .warning,
                check: name,
                file: project.source(of: encryptionKey),
                problem: "The encryption setting is missing, so App Store Connect asks about it for new builds",
                fix: "Add \(encryptionKey) and set it to NO if the app only uses exempt encryption such as HTTPS"
            ))
        }

        // TODO: Version and build number (error).
        // CFBundleShortVersionString and CFBundleVersion must exist and be one to three
        // whole numbers separated by dots: "1.2.0" is fine, "1.0-beta" is not.
        // If the value still contains "$(", it could not be worked out: do not report it.

        // TODO: Placeholder bundle ID (error).
        // CFBundleIdentifier starting with "com.example." or "com.yourcompany.".

        // TODO: App icon (error).
        // project.appIcons is empty, or an .appiconset has no image. Its Contents.json lists
        // "images", and an entry with a picture has a "filename". An .icon folder is fine.

        // TODO: Network security (warning).
        // NSAppTransportSecurity is a dictionary. Report it when NSAllowsArbitraryLoads is true.

        // TODO: Leftover text (warning).
        // Look for "lorem ipsum" and "TODO" inside quoted text, not in code comments.

        return findings
    }
}
