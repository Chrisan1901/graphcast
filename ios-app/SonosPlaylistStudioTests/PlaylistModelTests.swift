import XCTest
import SwiftData
@testable import SonosPlaylistStudio

@MainActor
final class PlaylistModelTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext!

    override func setUpWithError() throws {
        let schema = Schema([Playlist.self, PlaylistTrack.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        container = try ModelContainer(for: schema, configurations: [configuration])
        context = ModelContext(container)
    }

    private func makeBrowseItem(id: String, title: String) -> SonosBrowseItem {
        SonosBrowseItem(
            id: id,
            parentID: "FV:2",
            title: title,
            artist: "Artist",
            album: "Album",
            artworkURL: nil,
            uri: "x-sonos-http:\(id)",
            isContainer: false,
            rawDIDLFragment: "<item id=\"\(id)\"></item>"
        )
    }

    func testAppendTrackAssignsIncrementingPositions() {
        let playlist = Playlist(name: "Road Trip")
        context.insert(playlist)

        playlist.appendTrack(from: makeBrowseItem(id: "a", title: "First"))
        playlist.appendTrack(from: makeBrowseItem(id: "b", title: "Second"))
        playlist.appendTrack(from: makeBrowseItem(id: "c", title: "Third"))

        XCTAssertEqual(playlist.orderedTracks.map(\.title), ["First", "Second", "Third"])
        XCTAssertEqual(playlist.orderedTracks.map(\.position), [0, 1, 2])
    }

    func testRemoveTracksRenumbersRemainingPositions() {
        let playlist = Playlist(name: "Road Trip")
        context.insert(playlist)
        ["First", "Second", "Third"].forEach { playlist.appendTrack(from: makeBrowseItem(id: $0, title: $0)) }

        playlist.removeTracks(at: IndexSet(integer: 1)) // remove "Second"

        XCTAssertEqual(playlist.orderedTracks.map(\.title), ["First", "Third"])
        XCTAssertEqual(playlist.orderedTracks.map(\.position), [0, 1])
    }

    func testMoveTracksReordersPositions() {
        let playlist = Playlist(name: "Road Trip")
        context.insert(playlist)
        ["First", "Second", "Third"].forEach { playlist.appendTrack(from: makeBrowseItem(id: $0, title: $0)) }

        playlist.moveTracks(fromOffsets: IndexSet(integer: 0), toOffset: 3) // move "First" to the end

        XCTAssertEqual(playlist.orderedTracks.map(\.title), ["Second", "Third", "First"])
        XCTAssertEqual(playlist.orderedTracks.map(\.position), [0, 1, 2])
    }
}
