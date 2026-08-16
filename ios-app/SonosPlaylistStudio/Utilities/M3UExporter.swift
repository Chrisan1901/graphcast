import Foundation

/// Exports a playlist as an extended M3U file — a portable backup/reference
/// format, useful outside Sonos entirely, alongside the primary "Send to
/// Sonos" path.
enum M3UExporter {
    static func contents(playlist: Playlist) -> String {
        var lines = ["#EXTM3U"]
        for track in playlist.orderedTracks {
            let duration = -1
            let title = [track.artist, track.title].compactMap { $0 }.joined(separator: " - ")
            lines.append("#EXTINF:\(duration),\(title)")
            lines.append(track.sonosURI)
        }
        return lines.joined(separator: "\n") + "\n"
    }

    /// Writes the playlist to a temp file suitable for a share sheet.
    static func exportToTemporaryFile(playlist: Playlist) -> URL? {
        let sanitizedName = playlist.name
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: "-")
        let fileName = (sanitizedName.isEmpty ? "playlist" : sanitizedName) + ".m3u8"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        do {
            try contents(playlist: playlist).write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }
}
