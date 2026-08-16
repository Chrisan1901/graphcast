import SwiftUI
import SwiftData

struct PlaylistsListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Playlist.updatedAt, order: .reverse) private var playlists: [Playlist]

    @State private var isPresentingNewPlaylistPrompt = false
    @State private var newPlaylistName = ""

    var body: some View {
        List {
            if playlists.isEmpty {
                ContentUnavailableView(
                    "No Playlists Yet",
                    systemImage: "music.note.list",
                    description: Text("Tap + to start a new playlist, then add tracks from your Sonos Favorites and library.")
                )
                .listRowSeparator(.hidden)
            }
            ForEach(playlists) { playlist in
                NavigationLink(value: playlist) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(playlist.name).font(.headline)
                        Text("\(playlist.tracks.count) track\(playlist.tracks.count == 1 ? "" : "s")")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .onDelete(perform: deletePlaylists)
        }
        .navigationTitle("Playlists")
        .navigationDestination(for: Playlist.self) { playlist in
            PlaylistEditorView(playlist: playlist)
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    newPlaylistName = ""
                    isPresentingNewPlaylistPrompt = true
                } label: {
                    Label("New Playlist", systemImage: "plus")
                }
            }
        }
        .alert("New Playlist", isPresented: $isPresentingNewPlaylistPrompt) {
            TextField("Playlist name", text: $newPlaylistName)
            Button("Cancel", role: .cancel) {}
            Button("Create") { createPlaylist() }
                .disabled(newPlaylistName.trimmingCharacters(in: .whitespaces).isEmpty)
        }
    }

    private func createPlaylist() {
        let trimmed = newPlaylistName.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        let playlist = Playlist(name: trimmed)
        modelContext.insert(playlist)
    }

    private func deletePlaylists(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(playlists[index])
        }
    }
}

#Preview {
    NavigationStack {
        PlaylistsListView()
    }
    .modelContainer(for: [Playlist.self, PlaylistTrack.self], inMemory: true)
    .environment(RoomStore())
}
