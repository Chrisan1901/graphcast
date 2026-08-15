import Foundation
import Darwin

/// Finds Sonos players on the local network using SSDP (the discovery half of
/// UPnP): broadcast a multicast "M-SEARCH" for `urn:schemas-upnp-org:device:ZonePlayer:1`
/// and collect whichever players reply within the search window.
///
/// This talks to a plain UDP socket instead of `Network.framework`, because a
/// `NWConnection` "connected" to the multicast address only accepts replies
/// from that same address — but SSDP replies arrive as unicast datagrams from
/// each player's own IP, which a connected socket would silently drop.
actor SSDPDiscovery {
    private let multicastAddress = "239.255.255.250"
    private let multicastPort: UInt16 = 1900
    private let searchTarget = "urn:schemas-upnp-org:device:ZonePlayer:1"

    /// Sends an M-SEARCH and returns every distinct player LOCATION URL that
    /// replied before `timeout` elapses.
    func discoverDeviceDescriptionURLs(timeout: TimeInterval = 3.0) async throws -> [URL] {
        let fd = socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP)
        guard fd >= 0 else { throw SonosError.discoveryTimedOut }
        defer { close(fd) }

        var reuse: Int32 = 1
        setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &reuse, socklen_t(MemoryLayout<Int32>.size))

        var timeoutVal = timeval(tv_sec: 1, tv_usec: 0)
        setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &timeoutVal, socklen_t(MemoryLayout<timeval>.size))

        var localAddr = sockaddr_in()
        localAddr.sin_family = sa_family_t(AF_INET)
        localAddr.sin_addr.s_addr = INADDR_ANY
        localAddr.sin_port = 0
        let bindResult = withUnsafePointer(to: &localAddr) { ptr -> Int32 in
            ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockaddrPtr in
                bind(fd, sockaddrPtr, socklen_t(MemoryLayout<sockaddr_in>.size))
            }
        }
        guard bindResult == 0 else { throw SonosError.discoveryTimedOut }

        let message = """
        M-SEARCH * HTTP/1.1\r
        HOST: \(multicastAddress):\(multicastPort)\r
        MAN: "ssdp:discover"\r
        MX: 2\r
        ST: \(searchTarget)\r
        \r\n
        """
        let messageData = [UInt8](message.utf8)

        var destAddr = sockaddr_in()
        destAddr.sin_family = sa_family_t(AF_INET)
        destAddr.sin_port = multicastPort.bigEndian
        inet_pton(AF_INET, multicastAddress, &destAddr.sin_addr)

        // Send the search a few times — UDP is unreliable and Sonos players
        // don't always answer the first M-SEARCH.
        for _ in 0..<3 {
            _ = withUnsafePointer(to: &destAddr) { ptr -> Int in
                ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockaddrPtr in
                    messageData.withUnsafeBufferPointer { buf in
                        sendto(fd, buf.baseAddress, buf.count, 0, sockaddrPtr, socklen_t(MemoryLayout<sockaddr_in>.size))
                    }
                }
            }
            try await Task.sleep(nanoseconds: 150_000_000)
        }

        var locations = Set<URL>()
        let deadline = Date().addingTimeInterval(timeout)
        var buffer = [UInt8](repeating: 0, count: 4096)

        while Date() < deadline {
            let received = recv(fd, &buffer, buffer.count, 0)
            if received > 0, let response = String(bytes: buffer[0..<received], encoding: .utf8) {
                if let location = Self.parseLocation(from: response) {
                    locations.insert(location)
                }
            }
            // recv() with SO_RCVTIMEO throws EAGAIN/EWOULDBLOCK on timeout; loop
            // back around and re-check the overall deadline either way.
        }

        return Array(locations)
    }

    static func parseLocation(from response: String) -> URL? {
        for line in response.split(separator: "\r\n") {
            let parts = line.split(separator: ":", maxSplits: 1)
            guard parts.count == 2, parts[0].uppercased().trimmingCharacters(in: .whitespaces) == "LOCATION" else { continue }
            let value = parts[1].trimmingCharacters(in: .whitespaces)
            return URL(string: value)
        }
        return nil
    }
}
