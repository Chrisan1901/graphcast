import Foundation

/// Wraps the `AVTransport` service actions needed to turn a locally-authored
/// `Playlist` into a real, named Sonos playlist: queue every track on a
/// chosen room, then `SaveQueue` — the exact mechanism the Sonos app itself
/// uses when you tap "Save Queue as Sonos Playlist".
enum SonosAVTransportService {
    static let serviceType = "urn:schemas-upnp-org:service:AVTransport:1"

    enum PublishMode {
        /// Replace the room's current queue, then save it as a brand-new
        /// Sonos playlist.
        case createNew
        /// Append every track to an already-published Sonos playlist
        /// (identified by its `SQ:` object ID) without touching the queue.
        case appendToExisting(objectID: String)
    }

    /// Result of a successful `createNew` publish: the Sonos-assigned
    /// playlist object ID, worth remembering so a later publish can append
    /// instead of creating a duplicate playlist.
    @discardableResult
    static func publish(_ playlist: Playlist, to room: SonosRoom, mode: PublishMode) async throws -> String? {
        switch mode {
        case .createNew:
            try await removeAllTracksFromQueue(room: room)
            for track in playlist.orderedTracks {
                try await addURIToQueue(uri: track.sonosURI, metadata: track.sonosMetadataXML, room: room)
            }
            return try await saveQueueAsNewPlaylist(title: playlist.name, room: room)

        case .appendToExisting(let objectID):
            for track in playlist.orderedTracks {
                try await addURIToSavedQueue(objectID: objectID, uri: track.sonosURI, metadata: track.sonosMetadataXML, room: room)
            }
            return nil
        }
    }

    static func removeAllTracksFromQueue(room: SonosRoom) async throws {
        _ = try await SOAPClient.send(
            action: "RemoveAllTracksFromQueue",
            serviceType: serviceType,
            controlURL: room.avTransportControlURL,
            arguments: [("InstanceID", "0")]
        )
    }

    static func addURIToQueue(uri: String, metadata: String, room: SonosRoom) async throws {
        _ = try await SOAPClient.send(
            action: "AddURIToQueue",
            serviceType: serviceType,
            controlURL: room.avTransportControlURL,
            arguments: [
                ("InstanceID", "0"),
                ("EnqueuedURI", uri),
                ("EnqueuedURIMetaData", metadata),
                ("DesiredFirstTrackNumberEnqueued", "0"),
                ("EnqueueAsNext", "0"),
            ]
        )
    }

    /// Saves the room's current queue as a new named Sonos playlist and
    /// returns its assigned `SQ:` object ID.
    static func saveQueueAsNewPlaylist(title: String, room: SonosRoom) async throws -> String? {
        let data = try await SOAPClient.send(
            action: "SaveQueue",
            serviceType: serviceType,
            controlURL: room.avTransportControlURL,
            arguments: [
                ("InstanceID", "0"),
                ("Title", title),
                ("ObjectID", ""),
            ]
        )
        return SingleElementExtractor.extract(element: "AssignedObjectID", from: data)
    }

    static func addURIToSavedQueue(objectID: String, uri: String, metadata: String, room: SonosRoom) async throws {
        _ = try await SOAPClient.send(
            action: "AddURIToSavedQueue",
            serviceType: serviceType,
            controlURL: room.avTransportControlURL,
            arguments: [
                ("InstanceID", "0"),
                ("UpdateID", "0"),
                ("ObjectID", objectID),
                ("EnqueuedURI", uri),
                ("EnqueuedURIMetaData", metadata),
                ("AddAtIndex", "4294967295"),
            ]
        )
    }
}

/// Pulls one named element's text content out of a flat SOAP response body.
enum SingleElementExtractor {
    static func extract(element: String, from data: Data) -> String? {
        let parser = XMLParser(data: data)
        let delegate = Delegate(target: element)
        parser.delegate = delegate
        parser.parse()
        return delegate.value
    }

    private final class Delegate: NSObject, XMLParserDelegate {
        let target: String
        var value: String?
        private var currentText = ""
        private var insideTarget = false

        init(target: String) { self.target = target }

        func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
            if elementName == target {
                insideTarget = true
                currentText = ""
            }
        }

        func parser(_ parser: XMLParser, foundCharacters string: String) {
            if insideTarget { currentText += string }
        }

        func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
            if elementName == target {
                value = currentText.trimmingCharacters(in: .whitespacesAndNewlines)
                insideTarget = false
            }
        }
    }
}
