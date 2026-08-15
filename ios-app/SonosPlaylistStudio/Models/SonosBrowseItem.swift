import Foundation

/// A single entry returned by a `ContentDirectory.Browse` call: either a
/// container (folder, favorite, playlist) you can browse into, or a
/// playable track you can add to a draft playlist.
struct SonosBrowseItem: Identifiable, Hashable {
    var id: String
    var parentID: String
    var title: String
    var artist: String?
    var album: String?
    var artworkURL: URL?
    var uri: String
    var isContainer: Bool
    /// The original `<item>…</item>` or `<container>…</container>` DIDL-Lite
    /// fragment as returned by the player, reused verbatim as queue metadata.
    var rawDIDLFragment: String
}
