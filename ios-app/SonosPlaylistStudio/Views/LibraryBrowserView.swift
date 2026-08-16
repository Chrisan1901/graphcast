import SwiftUI

struct LibraryBrowserView: View {
    let room: SonosRoom
    let playlist: Playlist
    let onDone: () -> Void

    @State private var viewModel: LibraryBrowserViewModel
    @State private var selection = Set<String>()

    init(room: SonosRoom, rootTitle: String, rootObjectID: String, playlist: Playlist, onDone: @escaping () -> Void) {
        self.room = room
        self.playlist = playlist
        self.onDone = onDone
        _viewModel = State(initialValue: LibraryBrowserViewModel(room: room, rootTitle: rootTitle, rootObjectID: rootObjectID))
    }

    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView("Loading…")
            } else if let error = viewModel.lastError {
                ContentUnavailableView("Couldn't Load", systemImage: "wifi.exclamationmark", description: Text(error))
            } else if viewModel.filteredItems.isEmpty {
                ContentUnavailableView("Nothing Here", systemImage: "tray")
            } else {
                List(viewModel.filteredItems) { item in
                    if item.isContainer {
                        Button {
                            Task { await viewModel.open(item) }
                        } label: {
                            HStack {
                                Image(systemName: "folder")
                                Text(item.title)
                                Spacer()
                                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
                            }
                        }
                        .buttonStyle(.plain)
                    } else {
                        LibraryItemRow(item: item, isSelected: selection.contains(item.id))
                            .contentShape(Rectangle())
                            .onTapGesture { toggle(item) }
                    }
                }
            }
        }
        .navigationTitle(viewModel.currentTitle)
        .searchable(text: $viewModel.searchText, prompt: "Search this list")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Add \(selection.count)") {
                    addSelection()
                }
                .disabled(selection.isEmpty)
            }
        }
        .task { await viewModel.loadCurrent() }
    }

    private func toggle(_ item: SonosBrowseItem) {
        if selection.contains(item.id) {
            selection.remove(item.id)
        } else {
            selection.insert(item.id)
        }
    }

    private func addSelection() {
        let chosen = viewModel.filteredItems.filter { selection.contains($0.id) }
        for item in chosen {
            playlist.appendTrack(from: item)
        }
        onDone()
    }
}

private struct LibraryItemRow: View {
    let item: SonosBrowseItem
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)

            AsyncImage(url: item.artworkURL) { image in
                image.resizable().aspectRatio(contentMode: .fill)
            } placeholder: {
                Image(systemName: "music.note")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.secondary.opacity(0.15))
            }
            .frame(width: 40, height: 40)
            .clipShape(RoundedRectangle(cornerRadius: 5))

            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                if let artist = item.artist {
                    Text(artist).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }
}
