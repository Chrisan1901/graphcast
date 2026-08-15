import SwiftUI

struct RootTabView: View {
    var body: some View {
        TabView {
            NavigationStack {
                PlaylistsListView()
            }
            .tabItem { Label("Playlists", systemImage: "music.note.list") }

            NavigationStack {
                RoomsView()
            }
            .tabItem { Label("Sonos Rooms", systemImage: "hifispeaker.2") }

            NavigationStack {
                SettingsView()
            }
            .tabItem { Label("Settings", systemImage: "gearshape") }
        }
    }
}

#Preview {
    RootTabView()
        .environment(RoomStore())
}
