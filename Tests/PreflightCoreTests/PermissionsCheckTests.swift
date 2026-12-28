import Testing

@testable import PreflightCore

/// Owner: Member 3. Delete `.disabled(...)` from a test when you start on its rule.
@Suite struct PermissionsCheckTests {
    let cameraCode = ["A.swift": "AVCaptureDevice.requestAccess(for: .video) { _ in }"]

    @Test func reportsMissingCameraText() throws {
        let findings = PermissionsCheck.run(on: try makeProject(files: cameraCode))
        #expect(findings.map(\.severity) == [.error])
        #expect(findings.first?.file == "A.swift:1")
    }

    @Test func acceptsClearCameraText() throws {
        let text = SettingValue.string("SnapNote uses the camera to add photos to your notes.")
        let project = try makeProject(settings: ["NSCameraUsageDescription": text], files: cameraCode)
        #expect(PermissionsCheck.run(on: project).isEmpty)
    }

    @Test func ignoresPermissionsTheAppDoesNotUse() throws {
        #expect(PermissionsCheck.run(on: try makeProject(files: ["A.swift": "PhotosPicker(selection: $item)"])).isEmpty)
    }

    @Test(.disabled("TODO: location permission text"))
    func reportsMissingLocationText() throws {
        let project = try makeProject(files: ["A.swift": "manager.requestWhenInUseAuthorization()"])
        #expect(PermissionsCheck.run(on: project).mention("location"))
    }

    @Test(.disabled("TODO: photo library permission text"))
    func reportsMissingPhotoText() throws {
        let project = try makeProject(files: ["A.swift": "PHPhotoLibrary.requestAuthorization(for: .readWrite) { _ in }"])
        #expect(PermissionsCheck.run(on: project).mention("photo"))
    }

    @Test(.disabled("TODO: vague permission text"), arguments: ["We need this", "Camera"])
    func reportsVagueText(text: String) throws {
        let project = try makeProject(settings: ["NSCameraUsageDescription": .string(text)], files: cameraCode)
        #expect(PermissionsCheck.run(on: project).map(\.severity) == [.warning])
    }
}
