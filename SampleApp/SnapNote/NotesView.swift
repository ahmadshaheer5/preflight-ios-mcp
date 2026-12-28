import SwiftUI

struct NotesView: View {
    @AppStorage("sortByDate") private var sortByDate = true
    @State private var camera = CameraAccess()
    @State private var location = LocationAccess()

    var body: some View {
        List {
            Text("Lorem ipsum dolor sit amet")
            Toggle("Sort by date", isOn: $sortByDate)
            Button("Add a photo") { camera.ask() }
            Button("Tag my location") { location.ask() }
        }
    }
}
