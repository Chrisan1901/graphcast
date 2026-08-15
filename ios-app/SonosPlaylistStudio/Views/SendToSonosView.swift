import SwiftUI

struct SendToSonosView: View {
    let playlist: Playlist
    @Environment(RoomStore.self) private var roomStore
    @Environment(\.dismiss) private var dismiss

    @State private var selectedRoom: SonosRoom?
    @State private var createNew = true
    @State private var viewModel = SendToSonosViewModel()

    var body: some View {
        NavigationStack {
            Form {
                Section("Room") {
                    if roomStore.rooms.isEmpty {
                        Text("No Sonos rooms known yet — find one in the Rooms tab first.")
                            .foregroundStyle(.secondary)
                    } else {
                        Picker("Room", selection: $selectedRoom) {
                            Text("Choose a room").tag(SonosRoom?.none)
                            ForEach(roomStore.rooms) { room in
                                Text(room.roomName).tag(Optional(room))
                            }
                        }
                    }
                }

                if playlist.lastPublishedSonosObjectID != nil {
                    Section("Mode") {
                        Picker("Mode", selection: $createNew) {
                            Text("Save as new Sonos playlist").tag(true)
                            Text("Add new tracks to previously published playlist").tag(false)
                        }
                        .pickerStyle(.inline)
                    }
                } else {
                    Section {
                        Text("This will replace the room's current queue with this playlist's tracks, then save it as a new Sonos playlist named \"\(playlist.name)\".")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                switch viewModel.phase {
                case .publishing:
                    Section {
                        HStack {
                            ProgressView()
                            Text("Sending \(playlist.tracks.count) tracks…")
                        }
                    }
                case .done:
                    Section {
                        Label("Sent to Sonos", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    }
                case .failed(let message):
                    Section {
                        Text(message).foregroundStyle(.red)
                    }
                case .idle:
                    EmptyView()
                }
            }
            .navigationTitle("Send to Sonos")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(viewModel.phase == .done ? "Done" : "Cancel") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Send") {
                        guard let selectedRoom else { return }
                        Task { await viewModel.publish(playlist, to: selectedRoom, createNew: createNew) }
                    }
                    .disabled(selectedRoom == nil || viewModel.phase == .publishing)
                }
            }
        }
    }
}
