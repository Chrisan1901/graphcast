import Foundation
import Observation

/// App-wide list of known Sonos rooms: whatever the last SSDP scan found,
/// plus any manually-entered IPs, persisted across launches so the user
/// isn't forced to re-scan the network every time they open the app.
@Observable
final class RoomStore {
    private(set) var rooms: [SonosRoom] = []
    private(set) var isSearching = false
    var lastError: String?

    private let discovery = SSDPDiscovery()
    private let defaultsKey = "com.sonosplayliststudio.knownRooms"

    init() {
        rooms = Self.loadPersistedRooms(key: defaultsKey)
    }

    @MainActor
    func search() async {
        isSearching = true
        lastError = nil
        defer { isSearching = false }

        do {
            let locations = try await discovery.discoverDeviceDescriptionURLs()
            if locations.isEmpty && rooms.isEmpty {
                lastError = SonosError.discoveryTimedOut.errorDescription
                return
            }

            var found: [SonosRoom] = []
            for location in locations {
                if let room = try? await SonosDeviceDescription.fetchRoom(from: location) {
                    found.append(room)
                }
            }
            mergeDiscovered(found)
        } catch {
            lastError = error.localizedDescription
        }
    }

    @MainActor
    func addManualRoom(ipAddress: String) async {
        let trimmed = ipAddress.trimmingCharacters(in: .whitespaces)
        guard Self.isValidIPv4(trimmed) else {
            lastError = SonosError.invalidManualAddress(ipAddress).errorDescription
            return
        }
        guard let locationURL = URL(string: "http://\(trimmed):1400/xml/device_description.xml") else {
            lastError = SonosError.invalidManualAddress(ipAddress).errorDescription
            return
        }
        do {
            let room = try await SonosDeviceDescription.fetchRoom(from: locationURL)
            mergeDiscovered([room])
        } catch {
            lastError = error.localizedDescription
        }
    }

    func remove(_ room: SonosRoom) {
        rooms.removeAll { $0.udn == room.udn }
        persist()
    }

    private func mergeDiscovered(_ found: [SonosRoom]) {
        var byUDN = Dictionary(uniqueKeysWithValues: rooms.map { ($0.udn, $0) })
        for room in found {
            byUDN[room.udn] = room
        }
        rooms = byUDN.values.sorted { $0.roomName < $1.roomName }
        persist()
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(rooms) else { return }
        UserDefaults.standard.set(data, forKey: defaultsKey)
    }

    private static func loadPersistedRooms(key: String) -> [SonosRoom] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let rooms = try? JSONDecoder().decode([SonosRoom].self, from: data) else {
            return []
        }
        return rooms
    }

    private static func isValidIPv4(_ text: String) -> Bool {
        let parts = text.split(separator: ".")
        guard parts.count == 4 else { return false }
        return parts.allSatisfy { part in
            guard let value = Int(part) else { return false }
            return (0...255).contains(value)
        }
    }
}
