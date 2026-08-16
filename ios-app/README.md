# Playlist Studio for Sonos

An iPhone/iPad app for building playlists and saving them directly onto your
Sonos system as real Sonos Playlists.

> **Not affiliated with Sonos, Inc.** This is an independent app built
> against Sonos speakers' local control protocol.

## Why this app works the way it does

Sonos doesn't offer a public cloud API for creating or editing playlists —
its documented [Control API](https://docs.sonos.com/reference/about-control-api)
can only *list* and *load* existing Sonos playlists, and full playlist
authoring is only available to approved music-service partners (SMAPI), not
to ordinary third-party apps.

What actually creates playlists — including in the official Sonos app itself
— is the **local UPnP control protocol** every Sonos player exposes on port
1400 of your home network. This is the same protocol used by long-standing
open-source projects like [python-soco](https://github.com/SoCo/SoCo) and
`node-sonos`. This app talks that protocol directly:

1. **Discover** Sonos players on the Wi-Fi network via SSDP.
2. **Browse** a room's Sonos Favorites, saved Sonos Playlists, and music
   library via `ContentDirectory.Browse` — i.e. whatever you've already
   linked inside the official Sonos app (Apple Music, Spotify, local
   library, etc.). No extra sign-in required.
3. **Build** a draft playlist locally on the device (SwiftData), reordering
   and removing tracks freely before publishing anything.
4. **Publish**: queue the tracks on a chosen room via `AVTransport.AddURIToQueue`,
   then `AVTransport.SaveQueue` — exactly what the Sonos app does when you
   tap "Save Queue as Sonos Playlist". The result is a real playlist, visible
   in the official Sonos app on every device in the household.
5. Playlists can also be **exported as M3U** as a portable backup.

## Requirements

- Xcode 15.2 or later
- iOS / iPadOS 17.0+ (uses Swift's `Observation` framework and SwiftData)
- An iPhone/iPad and Sonos system on the same Wi-Fi network
- Local Network permission granted to the app (iOS will prompt automatically)

## Project layout

```
SonosPlaylistStudio/
  App/            App entry point, Info.plist
  Models/         SwiftData models (Playlist, PlaylistTrack) + plain structs (SonosRoom, SonosBrowseItem)
  Networking/      SSDP discovery, SOAP/UPnP client, DIDL-Lite parsing, ContentDirectory + AVTransport services
  ViewModels/      Observable view models (RoomStore, LibraryBrowserViewModel, SendToSonosViewModel)
  Views/           SwiftUI screens
  Utilities/       M3U export, share sheet wrapper
SonosPlaylistStudioTests/
  Unit tests for DIDL-Lite parsing, playlist reordering, and M3U export
```

## Building

Open `SonosPlaylistStudio.xcodeproj` in Xcode, select a Development Team
under the target's Signing settings, and run on a physical device or
simulator. (Local network discovery requires a physical device on the same
Wi-Fi as your Sonos system — the simulator can't reach it.)

If your Sonos system isn't found automatically (some routers block SSDP
multicast across VLANs/guest networks), use **Rooms → Add Manually** and
enter the player's IP address, found in the Sonos app under
**System → About My System**.

## Known limitations

- Tracks added via the "add by URI" fallback (for a raw Sonos URI) won't
  carry a streaming service's account token, so prefer picking tracks from
  the library browser (Favorites / Sonos Playlists / Music Library) whenever
  possible — those preserve the exact metadata Sonos needs to play
  service-backed tracks.
- "Send to Sonos" replacing the queue affects whatever is *currently playing*
  in that room; it doesn't touch already-saved Sonos playlists unless you
  choose "Add new tracks to previously published playlist".
- This app was developed without access to a macOS/Xcode toolchain or real
  Sonos hardware in the development environment, so it has not been
  build-verified or hardware-tested. Please build it in Xcode and test
  against your own Sonos system, and file issues for anything that doesn't
  work as described.
