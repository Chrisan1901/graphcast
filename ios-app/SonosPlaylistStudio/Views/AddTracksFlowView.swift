import SwiftUI

/// Sheet flow for adding tracks to a playlist: pick which Sonos room to
/// browse (any room in the household sees the same library/favorites, so
/// this is really "pick any room that's on"), then a starting point
/// (Favorites, Sonos Playlists, or the full Music Library), then browse.
struct AddTracksFlowView: View {
    let playlist: Playlist
    @Environment(RoomStore.self) private var roomStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if roomStore.rooms.isEmpty {
                    ContentUnavailableView(
                        "No Sonos Rooms",
                        systemImage: "hifispeaker.2",
                        description: Text("Find a Sonos room in the Rooms tab first.")
                    )
                } else {
                    List(roomStore.rooms) { room in
                        NavigationLink(room.roomName) {
                            SourcePickerView(room: room, playlist: playlist, onDone: { dismiss() })
                        }
                    }
                }
            }
            .navigationTitle("Add Tracks")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

private struct SourcePickerView: View {
    let room: SonosRoom
    let playlist: Playlist
    let onDone: () -> Void

    var body: some View {
        List {
            NavigationLink("Sonos Favorites") {
                LibraryBrowserView(
                    room: room,
                    rootTitle: "Sonos Favorites",
                    rootObjectID: SonosContentDirectoryService.WellKnownContainer.favorites,
                    playlist: playlist,
                    onDone: onDone
                )
            }
            NavigationLink("Sonos Playlists") {
                LibraryBrowserView(
                    room: room,
                    rootTitle: "Sonos Playlists",
                    rootObjectID: SonosContentDirectoryService.WellKnownContainer.sonosPlaylists,
                    playlist: playlist,
                    onDone: onDone
                )
            }
            NavigationLink("Music Library") {
                LibraryBrowserView(
                    room: room,
                    rootTitle: "Music Library",
                    rootObjectID: SonosContentDirectoryService.WellKnownContainer.musicLibraryRoot,
                    playlist: playlist,
                    onDone: onDone
                )
            }
        }
        .navigationTitle(room.roomName)
    }
}
