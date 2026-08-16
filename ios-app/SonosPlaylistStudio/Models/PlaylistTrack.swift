import Foundation
import SwiftData

/// One track inside a locally-authored `Playlist`.
/// `sonosURI` / `sonosMetadataXML` are the exact values Sonos needs to queue the
/// track again later (`AddURIToQueue`'s `EnqueuedURI` / `EnqueuedURIMetaData`),
/// captured verbatim at the moment the track was picked from the library browser.
@Model
final class PlaylistTrack {
    @Attribute(.unique) var id: UUID
    var title: String
    var artist: String?
    var album: String?
    var artworkURLString: String?
    var sonosURI: String
    var sonosMetadataXML: String
    var position: Int

    var playlist: Playlist?

    init(
        title: String,
        artist: String?,
        album: String?,
        artworkURLString: String?,
        sonosURI: String,
        sonosMetadataXML: String,
        position: Int
    ) {
        self.id = UUID()
        self.title = title
        self.artist = artist
        self.album = album
        self.artworkURLString = artworkURLString
        self.sonosURI = sonosURI
        self.sonosMetadataXML = sonosMetadataXML
        self.position = position
    }

    var artworkURL: URL? {
        artworkURLString.flatMap(URL.init(string:))
    }

    var subtitle: String {
        [artist, album].compactMap { $0 }.joined(separator: " — ")
    }
}
