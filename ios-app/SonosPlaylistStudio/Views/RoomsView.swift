import SwiftUI

struct RoomsView: View {
    @Environment(RoomStore.self) private var roomStore
    @State private var manualIPAddress = ""
    @State private var isPresentingManualEntry = false

    var body: some View {
        List {
            if let error = roomStore.lastError {
                Section {
                    Text(error).font(.footnote).foregroundStyle(.red)
                }
            }
            Section {
                if roomStore.rooms.isEmpty && !roomStore.isSearching {
                    ContentUnavailableView(
                        "No Rooms Found Yet",
                        systemImage: "hifispeaker.2",
                        description: Text("Tap Search to look for Sonos speakers on this Wi-Fi network.")
                    )
                }
                ForEach(roomStore.rooms) { room in
                    VStack(alignment: .leading) {
                        Text(room.roomName).font(.headline)
                        Text("\(room.modelName) · \(room.ipAddress)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .onDelete { offsets in
                    for index in offsets { roomStore.remove(roomStore.rooms[index]) }
                }
            }
        }
        .navigationTitle("Sonos Rooms")
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                if roomStore.isSearching {
                    ProgressView()
                } else {
                    Button {
                        Task { await roomStore.search() }
                    } label: {
                        Label("Search", systemImage: "arrow.clockwise")
                    }
                }
                Button {
                    manualIPAddress = ""
                    isPresentingManualEntry = true
                } label: {
                    Label("Add Manually", systemImage: "plus")
                }
            }
        }
        .task {
            if roomStore.rooms.isEmpty {
                await roomStore.search()
            }
        }
        .alert("Add Room by IP Address", isPresented: $isPresentingManualEntry) {
            TextField("e.g. 192.168.1.42", text: $manualIPAddress)
                .keyboardType(.numbersAndPunctuation)
            Button("Cancel", role: .cancel) {}
            Button("Add") {
                Task { await roomStore.addManualRoom(ipAddress: manualIPAddress) }
            }
        } message: {
            Text("Use this if automatic discovery can't find your Sonos system. Find the IP address in the Sonos app under System → About My System.")
        }
    }
}

#Preview {
    NavigationStack { RoomsView() }
        .environment(RoomStore())
}
