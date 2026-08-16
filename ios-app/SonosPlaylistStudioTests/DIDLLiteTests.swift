import XCTest
@testable import SonosPlaylistStudio

final class DIDLLiteTests: XCTestCase {
    func testParseItemsExtractsTrackMetadataAndRawFragment() {
        let resultXML = """
        <DIDL-Lite xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:upnp="urn:schemas-upnp-org:metadata-1-0/upnp/" xmlns="urn:schemas-upnp-org:metadata-1-0/DIDL-Lite/">
        <container id="FV:2" parentID="FV:0" restricted="1"><dc:title>My Favorites</dc:title><upnp:class>object.container</upnp:class></container>
        <item id="FV:2/0" parentID="FV:2" restricted="1"><dc:title>Song Title</dc:title><dc:creator>Some Artist</dc:creator><upnp:album>Some Album</upnp:album><upnp:albumArtURI>http://example.com/art.jpg</upnp:albumArtURI><res>x-sonos-spotify:track123</res><desc id="cdudn" nameSpace="urn:schemas-rinconnetworks-com:metadata-1-0/">SA_RINCON1234_X_#Svc1234-0-Token</desc><upnp:class>object.item.audioItem.musicTrack</upnp:class></item>
        </DIDL-Lite>
        """

        let items = DIDLLite.parseItems(fromResult: resultXML)

        XCTAssertEqual(items.count, 2)

        let container = items[0]
        XCTAssertTrue(container.isContainer)
        XCTAssertEqual(container.title, "My Favorites")
        XCTAssertEqual(container.id, "FV:2")

        let track = items[1]
        XCTAssertFalse(track.isContainer)
        XCTAssertEqual(track.title, "Song Title")
        XCTAssertEqual(track.artist, "Some Artist")
        XCTAssertEqual(track.album, "Some Album")
        XCTAssertEqual(track.uri, "x-sonos-spotify:track123")
        XCTAssertEqual(track.artworkURL, URL(string: "http://example.com/art.jpg"))

        // The <desc> service token must survive untouched for streaming
        // service tracks to be queueable later.
        XCTAssertTrue(track.rawDIDLFragment.contains("<desc id=\"cdudn\""))
        XCTAssertTrue(track.rawDIDLFragment.contains("SA_RINCON1234_X_#Svc1234-0-Token"))
        XCTAssertTrue(track.rawDIDLFragment.hasPrefix("<item id=\"FV:2/0\""))
        XCTAssertTrue(track.rawDIDLFragment.hasSuffix("</item>"))
    }

    func testParseItemsWithNoMatchesReturnsEmpty() {
        let items = DIDLLite.parseItems(fromResult: "<DIDL-Lite></DIDL-Lite>")
        XCTAssertTrue(items.isEmpty)
    }

    func testMinimalFragmentEscapesReservedCharacters() {
        let fragment = DIDLLite.minimalFragment(id: "1", title: "Rock & Roll <Live>", uri: "http://example.com/a.mp3")
        XCTAssertTrue(fragment.contains("Rock &amp; Roll &lt;Live&gt;"))
        XCTAssertTrue(fragment.contains("<res>http://example.com/a.mp3</res>"))
    }
}
