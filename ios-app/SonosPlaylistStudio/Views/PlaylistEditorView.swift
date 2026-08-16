import SwiftUI
import SwiftData

struct PlaylistEditorView: View {
    @Bindable var playlist: Playlist
    @Environment(RoomStore.self) private var roomStore

    @State private var isPresentingAddTrackFlow = false
    @State private var isPresentingSendToSonos = false
    @State private var isPresentingRename = false
    @State private var renameText = ""
    @State private var shareItems: [Any]?

    var body: some View {
        List {
            if playlist.tracks.isEmpty {
                ContentUnavailableView(
                    "No Tracks Yet",
                    systemImage: "music.note",
                    description: Text("Add tracks from a Sonos room's Favorites or Playlists.")
                )
                .listRowSeparator(.hidden)
            }
            ForEach(playlist.orderedTracks) { track in
                TrackRow(track: track)
            }
            .onDelete { offsets in playlist.removeTracks(at: offsets) }
            .onMove { source, destination in playlist.moveTracks(fromOffsets: source, toOffset: destination) }
        }
        .navigationTitle(playlist.name)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    isPresentingAddTrackFlow = true
                } label: {
                    Label("Add Tracks", systemImage: "plus")
                }
                Menu {
                    Button("Rename") {
                        renameText = playlist.name
                        isPresentingRename = true
                    }
                    Button("Export as M3U") {
                        shareItems = M3UExporter.exportToTemporaryFile(playlist: playlist).map { [$0] }
                    }
                    Button("Send to Sonos…", systemImage: "hifispeaker.2") {
                        isPresentingSendToSonos = true
                    }
                    .disabled(playlist.tracks.isEmpty)
                } label: {
                    Label("More", systemImage: "ellipsis.circle")
                }
            }
            ToolbarItem(placement: .navigationBarLeading) {
                EditButton()
            }
        }
        .sheet(isPresented: $isPresentingAddTrackFlow) {
            AddTracksFlowView(playlist: playlist)
        }
        .sheet(isPresented: $isPresentingSendToSonos) {
            SendToSonosView(playlist: playlist)
        }
        .sheet(item: Binding(
            get: { shareItems.map(ShareItemsBox.init) },
            set: { shareItems = $0?.items }
        )) { box in
            ShareSheet(items: box.items)
        }
        .alert("Rename Playlist", isPresented: $isPresentingRename) {
            TextField("Playlist name", text: $renameText)
            Button("Cancel", role: .cancel) {}
            Button("Save") {
                let trimmed = renameText.trimmingCharacters(in: .whitespaces)
                if !trimmed.isEmpty {
                    playlist.name = trimmed
                    playlist.updatedAt = .now
                }
            }
        }
    }
}

private struct ShareItemsBox: Identifiable {
    let items: [Any]
    var id: String { "share" }
}

private struct TrackRow: View {
    let track: PlaylistTrack

    var body: some View {
        HStack(spacing: 12) {
            AsyncImage(url: track.artworkURL) { image in
                image.resizable().aspectRatio(contentMode: .fill)
            } placeholder: {
                Image(systemName: "music.note")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.secondary.opacity(0.15))
            }
            .frame(width: 44, height: 44)
            .clipShape(RoundedRectangle(cornerRadius: 6))

            VStack(alignment: .leading, spacing: 2) {
                Text(track.title).font(.body)
                if !track.subtitle.isEmpty {
                    Text(track.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
    }
}
