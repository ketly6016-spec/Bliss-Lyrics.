# Bliss Lyrics — iPhone app and widget source

This folder contains the native SwiftUI app, a WidgetKit Home Screen widget, a Dynamic Island/Lock Screen Live Activity, ShazamKit song recognition, and LRCLIB lyrics lookup through the deployed Cloudflare Worker.

## What this version does
- User taps **Identify Song**; ShazamKit listens through the iPhone microphone for up to 15 seconds and identifies nearby music when the catalog matches.
- The app requests lyrics from `https://bliss-lyrics.ketly6016.workers.dev/api/lyrics`.
- On a successful lookup, it saves artist/title/lyrics to the App Group shared container, refreshes the Home Screen widget, and starts a Live Activity.
- Live Activity shows the song and a lyric preview. This initial implementation does not continuously time-sync each lyric line.

## Important iOS limits
- It does not silently inspect the protected audio stream inside Spotify, Apple Music, YouTube Music, or Audiomack.
- For music heard only inside AirPods/headphones, the iPhone microphone generally cannot hear the internal audio. Play music through a nearby speaker for microphone-based recognition.
- iOS schedules Home Screen widget refreshes; they are not continuous scrolling displays.
- Live Activities are started and updated by the app; they do not independently fetch lyrics from the network.
- Lyrics availability and redistribution rights depend on the lyrics provider and catalog.

## Build requirements
1. A Mac with Xcode 16 or later (or a compatible cloud Mac build service).
2. Install XcodeGen, then run `xcodegen generate` from this directory.
3. In Xcode, set your Apple Developer Team for both targets.
4. Register the App Group `group.com.blisslyrics.shared` for the App ID and both targets.
5. Enable ShazamKit for the App ID in Apple Developer account settings.
6. Build, sign, and install on a real iPhone to test microphone recognition, WidgetKit, and Live Activities.

No signed IPA or App Store/TestFlight build is included. This source has not been compiled in this environment because Xcode/macOS is unavailable.
