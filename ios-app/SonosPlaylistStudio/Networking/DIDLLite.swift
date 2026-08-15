import Foundation

/// DIDL-Lite is the XML dialect UPnP (and Sonos) uses to describe media items.
/// Every track/container Sonos hands us — and every track we queue back —
/// travels as a DIDL-Lite fragment.
enum DIDLLite {
    /// Splits a `Browse` response's `<Result>` payload (itself a full
    /// `<DIDL-Lite>` document, XML-escaped inside the SOAP response) into
    /// individual browse items, preserving each item's *exact* original XML —
    /// tracks from linked streaming services (Apple Music, Spotify, …) embed a
    /// `<desc>` element with the service's account token that MUST round-trip
    /// unchanged, or Sonos will refuse to queue the track later.
    static func parseItems(fromResult xml: String) -> [SonosBrowseItem] {
        let fragments = extractTopLevelFragments(xml)
        let metadata = DIDLMetadataParser.parse(xml)
        // Both lists are in document order, so pairing by index recombines
        // "what it means" (metadata) with "what to resend verbatim" (fragment).
        return zip(fragments, metadata).map { fragment, meta in
            SonosBrowseItem(
                id: meta.id,
                parentID: meta.parentID,
                title: meta.title,
                artist: meta.artist,
                album: meta.album,
                artworkURL: meta.artworkURLString.flatMap(URL.init(string:)),
                uri: meta.uri,
                isContainer: meta.isContainer,
                rawDIDLFragment: fragment
            )
        }
    }

    private static func extractTopLevelFragments(_ xml: String) -> [String] {
        // <item> and <container> never nest inside one another in a Browse
        // result, so a non-greedy match up to the matching close tag is safe.
        let pattern = "<(item|container)[\\s\\S]*?</\\1>"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let range = NSRange(xml.startIndex..<xml.endIndex, in: xml)
        return regex.matches(in: xml, range: range).compactMap { match in
            guard let matchRange = Range(match.range, in: xml) else { return nil }
            return String(xml[matchRange])
        }
    }

    /// Builds a minimal DIDL-Lite fragment for a track added by pasting a raw
    /// Sonos URI (the "advanced" fallback when nothing suitable turns up in
    /// Favorites). Works for direct stream/file URIs; it will NOT carry the
    /// `<desc>` service token a linked-streaming-service track needs, so
    /// prefer picking tracks from the library browser whenever possible.
    static func minimalFragment(id: String, title: String, uri: String) -> String {
        """
        <item id="\(SOAPClient.xmlEscape(id))" parentID="-1" restricted="1">\
        <dc:title>\(SOAPClient.xmlEscape(title))</dc:title>\
        <upnp:class>object.item.audioItem.musicTrack</upnp:class>\
        <res>\(SOAPClient.xmlEscape(uri))</res>\
        </item>
        """
    }
}

private struct DIDLItemMetadata {
    var id = ""
    var parentID = ""
    var title = ""
    var artist: String?
    var album: String?
    var artworkURLString: String?
    var uri = ""
    var isContainer = false
}

private final class DIDLMetadataParser: NSObject, XMLParserDelegate {
    private var items: [DIDLItemMetadata] = []
    private var current: DIDLItemMetadata?
    private var currentText = ""

    static func parse(_ xml: String) -> [DIDLItemMetadata] {
        guard let data = xml.data(using: .utf8) else { return [] }
        let parser = XMLParser(data: data)
        let delegate = DIDLMetadataParser()
        parser.delegate = delegate
        parser.parse()
        return delegate.items
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        currentText = ""
        switch elementName {
        case "item":
            var meta = DIDLItemMetadata()
            meta.id = attributeDict["id"] ?? ""
            meta.parentID = attributeDict["parentID"] ?? ""
            meta.isContainer = false
            current = meta
        case "container":
            var meta = DIDLItemMetadata()
            meta.id = attributeDict["id"] ?? ""
            meta.parentID = attributeDict["parentID"] ?? ""
            meta.isContainer = true
            current = meta
        case "res":
            break
        case "upnp:albumArtURI":
            break
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        currentText += string
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        let value = currentText.trimmingCharacters(in: .whitespacesAndNewlines)
        switch elementName {
        case "dc:title":
            current?.title = value
        case "dc:creator":
            current?.artist = value
        case "upnp:album":
            current?.album = value
        case "upnp:albumArtURI":
            current?.artworkURLString = value
        case "res":
            current?.uri = value
        case "item", "container":
            if let current { items.append(current) }
            current = nil
        default:
            break
        }
        currentText = ""
    }
}
