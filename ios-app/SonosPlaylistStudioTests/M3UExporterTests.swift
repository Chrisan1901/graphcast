import XCTest
import SwiftData
@testable import SonosPlaylistStudio

@MainActor
final class M3UExporterTests: XCTestCase {
    func testContentsIncludesHeaderAndEachTrack() throws {
        let schema = Schema([Playlist.self, PlaylistTrack.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let context = ModelContext(container)

        let playlist = Playlist(name: "Chill")
        context.insert(playlist)
        playlist.appendTrack(from: SonosBrowseItem(
            id: "1", parentID: "FV:2", title: "Track One", artist: "Artist One", album: nil,
            artworkURL: nil, uri: "x-sonos-http:1", isContainer: false, rawDIDLFragment: "<item/>"
        ))
        playlist.appendTrack(from: SonosBrowseItem(
            id: "2", parentID: "FV:2", title: "Track Two", artist: nil, album: nil,
            artworkURL: nil, uri: "x-sonos-http:2", isContainer: false, rawDIDLFragment: "<item/>"
        ))

        let m3u = M3UExporter.contents(playlist: playlist)

        XCTAssertTrue(m3u.hasPrefix("#EXTM3U\n"))
        XCTAssertTrue(m3u.contains("#EXTINF:-1,Artist One - Track One"))
        XCTAssertTrue(m3u.contains("x-sonos-http:1"))
        XCTAssertTrue(m3u.contains("#EXTINF:-1,Track Two"))
        XCTAssertTrue(m3u.contains("x-sonos-http:2"))
    }
}
