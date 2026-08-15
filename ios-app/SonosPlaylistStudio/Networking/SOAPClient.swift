import Foundation

/// Sends UPnP SOAP actions to a Sonos player's control endpoints
/// (`AVTransport`, `ContentDirectory`, …) and surfaces UPnP faults as
/// `SonosError.soapFault`.
enum SOAPClient {
    static func send(
        action: String,
        serviceType: String,
        controlURL: URL,
        arguments: [(name: String, value: String)],
        session: URLSession = .shared
    ) async throws -> Data {
        let argumentsXML = arguments
            .map { "<\($0.name)>\(xmlEscape($0.value))</\($0.name)>" }
            .joined()

        let body = """
        <?xml version="1.0" encoding="utf-8"?>
        <s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" s:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/">
        <s:Body>
        <u:\(action) xmlns:u="\(serviceType)">
        \(argumentsXML)
        </u:\(action)>
        </s:Body>
        </s:Envelope>
        """

        var request = URLRequest(url: controlURL)
        request.httpMethod = "POST"
        request.setValue("text/xml; charset=\"utf-8\"", forHTTPHeaderField: "Content-Type")
        request.setValue("\"\(serviceType)#\(action)\"", forHTTPHeaderField: "SOAPAction")
        request.httpBody = body.data(using: .utf8)
        request.timeoutInterval = 10

        let (data, response) = try await session.data(for: request)

        if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 500 {
            let fault = SOAPFaultParser.parse(data)
            throw SonosError.soapFault(action: action, code: fault?.code, description: fault?.description)
        }

        return data
    }

    /// Escapes text for use inside an XML element (not an attribute).
    static func xmlEscape(_ text: String) -> String {
        text
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&apos;")
    }
}

private enum SOAPFaultParser {
    static func parse(_ data: Data) -> (code: String?, description: String?)? {
        let parser = FaultXMLParser()
        guard parser.parse(data) else { return nil }
        return (parser.errorCode, parser.errorDescription)
    }
}

private final class FaultXMLParser: NSObject, XMLParserDelegate {
    private(set) var errorCode: String?
    private(set) var errorDescription: String?
    private var currentElement = ""
    private var currentText = ""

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
        case "errorCode":
            errorCode = value
        case "errorDescription":
            errorDescription = value
        default:
            break
        }
    }
}
