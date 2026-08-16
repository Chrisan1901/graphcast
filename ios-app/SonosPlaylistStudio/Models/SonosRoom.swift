import Foundation

/// A Sonos player ("room") discovered on the local network via SSDP,
/// or entered manually as a fallback when multicast discovery is blocked.
struct SonosRoom: Identifiable, Hashable, Codable {
    /// Unique Device Name reported by the player — stable across IP changes.
    var udn: String
    var roomName: String
    var modelName: String
    var ipAddress: String

    var id: String { udn }

    var baseURL: URL {
        URL(string: "http://\(ipAddress):1400")!
    }

    var avTransportControlURL: URL {
        baseURL.appendingPathComponent("MediaRenderer/AVTransport/Control")
    }

    var contentDirectoryControlURL: URL {
        baseURL.appendingPathComponent("MediaServer/ContentDirectory/Control")
    }
}
