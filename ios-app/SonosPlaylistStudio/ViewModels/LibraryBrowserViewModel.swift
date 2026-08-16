import Foundation
import Observation

/// Drives the container-by-container navigation through a room's Favorites /
/// Sonos Playlists / music library, plus in-place search within the current
/// folder — the source of tracks a user picks to build a draft playlist.
@Observable
final class LibraryBrowserViewModel {
    struct BreadcrumbEntry: Identifiable {
        let id: String
        let title: String
    }

    private(set) var items: [SonosBrowseItem] = []
    private(set) var isLoading = false
    private(set) var path: [BreadcrumbEntry] = []
    var lastError: String?
    var searchText = ""

    private let room: SonosRoom

    init(room: SonosRoom, rootTitle: String, rootObjectID: String) {
        self.room = room
        self.path = [BreadcrumbEntry(id: rootObjectID, title: rootTitle)]
    }

    var filteredItems: [SonosBrowseItem] {
        guard !searchText.isEmpty else { return items }
        return items.filter {
            $0.title.localizedCaseInsensitiveContains(searchText)
                || ($0.artist?.localizedCaseInsensitiveContains(searchText) ?? false)
                || ($0.album?.localizedCaseInsensitiveContains(searchText) ?? false)
        }
    }

    var currentTitle: String { path.last?.title ?? "" }
    var canGoBack: Bool { path.count > 1 }

    @MainActor
    func loadCurrent() async {
        guard let objectID = path.last?.id else { return }
        isLoading = true
        lastError = nil
        defer { isLoading = false }
        do {
            items = try await SonosContentDirectoryService.browse(objectID: objectID, room: room)
        } catch {
            lastError = error.localizedDescription
            items = []
        }
    }

    @MainActor
    func open(_ item: SonosBrowseItem) async {
        guard item.isContainer else { return }
        path.append(BreadcrumbEntry(id: item.id, title: item.title))
        searchText = ""
        await loadCurrent()
    }

    @MainActor
    func goBack() async {
        guard canGoBack else { return }
        path.removeLast()
        searchText = ""
        await loadCurrent()
    }
}
