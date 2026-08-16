import SwiftUI
import SwiftData

@main
struct PlaylistStudioApp: App {
    @State private var roomStore = RoomStore()

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([Playlist.self, PlaylistTrack.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Could not create SwiftData ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(roomStore)
        }
        .modelContainer(sharedModelContainer)
    }
}
