import SwiftUI

struct SettingsView: View {
    var body: some View {
        List {
            Section("How This Works") {
                Text("Playlist Studio talks directly to your Sonos speakers over your home Wi-Fi network — the same local protocol the official Sonos app uses. There's no Sonos account sign-in and no cloud service in between.")
                Text("Tracks you add come from whatever you've already linked inside the Sonos app (streaming services, your music library, Sonos Favorites). \"Send to Sonos\" saves your playlist as a real Sonos Playlist, visible in the official app on all your devices.")
            }
            Section("Requirements") {
                Label("iPhone/iPad and Sonos system on the same Wi-Fi network", systemImage: "wifi")
                Label("Local Network permission allowed for this app", systemImage: "lock.shield")
            }
            Section {
                Link(destination: URL(string: "https://support.sonos.com")!) {
                    Label("Sonos Support", systemImage: "questionmark.circle")
                }
            }
            Section {
                Text("Playlist Studio is an independent app and isn't affiliated with or endorsed by Sonos, Inc.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Settings")
    }
}

#Preview {
    NavigationStack { SettingsView() }
}
