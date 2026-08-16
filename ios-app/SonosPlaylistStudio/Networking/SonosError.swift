import Foundation

enum SonosError: LocalizedError {
    case discoveryTimedOut
    case invalidDeviceDescription(URL)
    case soapFault(action: String, code: String?, description: String?)
    case malformedResponse(action: String)
    case invalidManualAddress(String)
    case noRoomsSelected

    var errorDescription: String? {
        switch self {
        case .discoveryTimedOut:
            return "No Sonos speakers responded on the network. Make sure your iPhone/iPad and Sonos system are on the same Wi-Fi network, and that Local Network access is allowed in Settings."
        case .invalidDeviceDescription(let url):
            return "Couldn't read device information from \(url.absoluteString)."
        case .soapFault(let action, let code, let description):
            let reason = description ?? "unknown error"
            let codePart = code.map { " (UPnP error \($0))" } ?? ""
            return "\(action) failed: \(reason)\(codePart)."
        case .malformedResponse(let action):
            return "\(action) returned a response that couldn't be parsed."
        case .invalidManualAddress(let text):
            return "\"\(text)\" doesn't look like a valid IP address."
        case .noRoomsSelected:
            return "Choose at least one Sonos room first."
        }
    }
}
