import Foundation

/// Fetches and parses a Sonos player's `/xml/device_description.xml`
/// (the URL given in an SSDP LOCATION header) into a `SonosRoom`.
enum SonosDeviceDescription {
    static func fetchRoom(from locationURL: URL, session: URLSession = .shared) async throws -> SonosRoom {
        let (data, _) = try await session.data(from: locationURL)
        let parser = DeviceDescriptionParser()
        guard parser.parse(data), let roomName = parser.roomName, let udn = parser.udn else {
            throw SonosError.invalidDeviceDescription(locationURL)
        }
        guard let host = locationURL.host else {
            throw SonosError.invalidDeviceDescription(locationURL)
        }
        return SonosRoom(
            udn: udn,
            roomName: roomName,
            modelName: parser.modelName ?? "Sonos speaker",
            ipAddress: host
        )
    }
}

private final class DeviceDescriptionParser: NSObject, XMLParserDelegate {
    private(set) var roomName: String?
    private(set) var modelName: String?
    private(set) var udn: String?

    private var currentElement = ""
    private var currentText = ""
    private var friendlyName: String?

    func parse(_ data: Data) -> Bool {
        let parser = XMLParser(data: data)
        parser.delegate = self
        return parser.parse()
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        currentElement = elementName
        currentText = ""
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        currentText += string
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        let value = currentText.trimmingCharacters(in: .whitespacesAndNewlines)
        switch elementName {
        case "roomName":
            roomName = value
        case "friendlyName":
            friendlyName = value
        case "modelName":
            if modelName == nil { modelName = value }
        case "UDN":
            udn = value
        default:
            break
        }
        currentText = ""
    }

    func parserDidEndDocument(_ parser: XMLParser) {
        // Older firmware omits the Sonos-specific <roomName> extension; fall
        // back to <friendlyName>, which is usually "<Room> - <Model>".
        if roomName == nil, let friendlyName {
            roomName = friendlyName.components(separatedBy: " - ").first ?? friendlyName
        }
    }
}
