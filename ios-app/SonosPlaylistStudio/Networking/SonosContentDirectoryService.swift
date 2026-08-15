import Foundation

/// Wraps the `ContentDirectory` service's `Browse` action: this is how the
/// app reads a room's Sonos Favorites, saved Sonos Playlists, and music
/// library — everything the user already linked inside the official Sonos
/// app — without needing any credentials of our own.
enum SonosContentDirectoryService {
    static let serviceType = "urn:schemas-upnp-org:service:ContentDirectory:1"

    /// Well-known top-level containers every Sonos household exposes.
    enum WellKnownContainer {
        static let favorites = "FV:2"
        static let sonosPlaylists = "SQ:"
        static let musicLibraryRoot = "A:"
    }

    static func browse(
        objectID: String,
        room: SonosRoom,
        startIndex: Int = 0,
        requestedCount: Int = 200
    ) async throws -> [SonosBrowseItem] {
        let responseData = try await SOAPClient.send(
            action: "Browse",
            serviceType: serviceType,
            controlURL: room.contentDirectoryControlURL,
            arguments: [
                ("ObjectID", objectID),
                ("BrowseFlag", "BrowseDirectChildren"),
                ("Filter", "*"),
                ("StartingIndex", String(startIndex)),
                ("RequestedCount", String(requestedCount)),
                ("SortCriteria", ""),
            ]
        )

        guard let resultXML = BrowseResponseParser.extractResult(responseData) else {
            throw SonosError.malformedResponse(action: "Browse")
        }

        return DIDLLite.parseItems(fromResult: resultXML)
    }
}

private enum BrowseResponseParser {
    static func extractResult(_ data: Data) -> String? {
        let parser = XMLParser(data: data)
        let delegate = ResultElementParser()
        parser.delegate = delegate
        parser.parse()
        return delegate.result
    }
}

private final class ResultElementParser: NSObject, XMLParserDelegate {
    private(set) var result: String?
    private var currentText = ""
    private var insideResult = false

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        if elementName == "Result" {
            insideResult = true
            currentText = ""
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if insideResult { currentText += string }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        if elementName == "Result" {
            result = currentText
            insideResult = false
        }
    }
}
