import AVFoundation
import CoreLocation

@MainActor
final class CameraAccess {
    func ask() {
        Task { _ = await AVCaptureDevice.requestAccess(for: .video) }
    }
}

@MainActor
final class LocationAccess {
    private let manager = CLLocationManager()

    func ask() {
        manager.requestWhenInUseAuthorization()
    }
}
