import Foundation
import SwiftData

/// A user-authored playlist, persisted locally on the device.
/// Publishing it to Sonos (see `SonosAVTransportService`) copies its tracks
/// into a Sonos household playlist — this model is the local source of truth,
/// independent from whatever exists (or doesn't) on the speakers.
@Model
final class Playlist {
    @Attribute(.unique) var id: UUID
    var name: String
    var createdAt: Date
    var updatedAt: Date

    /// The Sonos "SQ:" object ID this playlist was last saved to, if any.
    /// Present once the playlist has been published to a household at least once,
    /// so subsequent publishes can append instead of creating a duplicate.
    var lastPublishedSonosObjectID: String?

    @Relationship(deleteRule: .cascade, inverse: \PlaylistTrack.playlist)
    var tracks: [PlaylistTrack] = []

    init(name: String) {
        self.id = UUID()
        self.name = name
        self.createdAt = .now
        self.updatedAt = .now
    }

    var orderedTracks: [PlaylistTrack] {
        tracks.sorted { $0.position < $1.position }
    }

    func appendTrack(from item: SonosBrowseItem) {
        let nextPosition = (tracks.map(\.position).max() ?? -1) + 1
        let track = PlaylistTrack(
            title: item.title,
            artist: item.artist,
            album: item.album,
            artworkURLString: item.artworkURL?.absoluteString,
            sonosURI: item.uri,
            sonosMetadataXML: item.rawDIDLFragment,
            position: nextPosition
        )
        track.playlist = self
        tracks.append(track)
        updatedAt = .now
    }

    func removeTracks(at offsets: IndexSet) {
        let ordered = orderedTracks
        let toRemove = Set(offsets.map { ordered[$0].id })
        tracks.removeAll { toRemove.contains($0.id) }
        renumberTracks()
        updatedAt = .now
    }

    func moveTracks(fromOffsets source: IndexSet, toOffset destination: Int) {
        var ordered = orderedTracks
        ordered.move(fromOffsets: source, toOffset: destination)
        for (index, track) in ordered.enumerated() {
            track.position = index
        }
        updatedAt = .now
    }

    private func renumberTracks() {
        for (index, track) in orderedTracks.enumerated() {
            track.position = index
        }
    }
}
