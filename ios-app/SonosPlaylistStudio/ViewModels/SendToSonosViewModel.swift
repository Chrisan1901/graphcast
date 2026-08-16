import Foundation
import Observation

@Observable
final class SendToSonosViewModel {
    enum Phase: Equatable {
        case idle
        case publishing
        case done
        case failed(String)
    }

    private(set) var phase: Phase = .idle

    @MainActor
    func publish(_ playlist: Playlist, to room: SonosRoom, createNew: Bool) async {
        phase = .publishing
        do {
            if createNew {
                let assignedID = try await SonosAVTransportService.publish(playlist, to: room, mode: .createNew)
                if let assignedID {
                    playlist.lastPublishedSonosObjectID = assignedID
                }
            } else if let existingID = playlist.lastPublishedSonosObjectID {
                try await SonosAVTransportService.publish(playlist, to: room, mode: .appendToExisting(objectID: existingID))
            } else {
                throw SonosError.malformedResponse(action: "Publish")
            }
            phase = .done
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }

    func reset() {
        phase = .idle
    }
}
