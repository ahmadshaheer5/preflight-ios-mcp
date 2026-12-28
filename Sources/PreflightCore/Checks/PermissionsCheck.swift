import Foundation

/// Owner: Member 3. Finds missing or vague permission text (the message iOS shows
/// when the app asks for the camera, location or photos).
///
/// The camera rule works already, as an example. Add the others from `notCheckedYet`,
/// and turn on the matching tests in PermissionsCheckTests.swift.
public enum PermissionsCheck: PreflightCheck {
    public static let name = "permissions"

    public static let notCheckedYet = [
        "location permission text",
        "photo library permission text",
        "vague permission text",
    ]

    struct Rule {
        var permission: String
        var key: String
        /// Code that means the app needs this permission.
        var words: [String]
    }

    static let rules = [
        Rule(
            permission: "Camera", key: "NSCameraUsageDescription",
            words: ["AVCaptureDevice.requestAccess(for: .video", "AVCaptureDevice.default(for: .video", ".sourceType = .camera"])
        // TODO: Location. Key NSLocationWhenInUseUsageDescription, word "requestWhenInUseAuthorization".
        // TODO: Photos. Key NSPhotoLibraryUsageDescription, word "PHPhotoLibrary.requestAuthorization".
        //       Do not add PhotosPicker or PHPickerViewController: they need no permission.
    ]

    public static func run(on project: ProjectInfo) -> [Finding] {
        var findings: [Finding] = []

        for rule in rules {
            guard let location = project.firstUse(of: rule.words) else { continue }
            let text = project.settings[rule.key]?.stringValue ?? ""
            if text.allSatisfy(\.isWhitespace) {
                findings.append(Finding(
                    severity: .error,
                    check: name,
                    file: location,
                    problem: "\(rule.permission) permission text is missing, so the app crashes when it asks for access",
                    fix: "Add \(rule.key) to Info.plist and say what the app uses it for"
                ))
            }
            // TODO: Vague text (warning). Very short text, or phrases such as "we need this"
            // and "for app functionality", that do not say what the access is used for.
        }

        return findings
    }
}
