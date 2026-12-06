import SwiftUI
import WidgetKit

@main
struct BlissLyricsApp: App {
    @StateObject private var spotify = SpotifyPlaybackManager()

    var body: some Scene {
        WindowGroup {
            ContentView(spotify: spotify)
                .onOpenURL { spotify.handleURL($0) }
        }
    }
}

struct ContentView: View {
    @ObservedObject var spotify: SpotifyPlaybackManager
    @State private var artist = ""
    @State private var title = ""
    @State private var album = ""
    @State private var lyrics = ""
    @State private var artworkURL = ""
    @State private var source = "Not identified"
    @State private var status = "Connect Spotify or identify music nearby."
    @StateObject private var recognizer = MusicRecognitionService()

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.055, green: 0.075, blue: 0.065).ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("BLISS LYRICS").font(.system(size: 13, weight: .black, design: .rounded)).tracking(2).foregroundStyle(Color(red: 0.76, green: 0.94, blue: 0.38))
                            Text("Hear it. Find it.\nRead every line.").font(.system(size: 34, weight: .bold, design: .rounded)).foregroundStyle(.white)
                        }
                        Button {
                            spotify.connect()
                        } label: {
                            Label(spotify.isConnected ? "Spotify Connected" : "Connect Spotify", systemImage: "music.note")
                                .font(.headline.bold()).frame(maxWidth: .infinity).padding(.vertical, 16)
                                .background(Color(red: 0.76, green: 0.94, blue: 0.38), in: RoundedRectangle(cornerRadius: 15)).foregroundStyle(.black)
                        }
                        Text(spotify.status).font(.footnote).foregroundStyle(Color(red: 0.76, green: 0.94, blue: 0.38))
                        Button {
                            Task { await recognizer.identify() }
                        } label: {
                            Label(recognizer.isListening ? "Listening…" : "Identify Nearby Music", systemImage: "waveform")
                                .font(.headline.bold()).frame(maxWidth: .infinity).padding(.vertical, 14)
                                .background(.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 15)).foregroundStyle(.white)
                        }.disabled(recognizer.isListening)
                        Text(recognizer.status).font(.footnote).foregroundStyle(.white.opacity(0.65))
                        VStack(alignment: .leading, spacing: 10) {
                            Text(title.isEmpty ? "NOW SHOWING · NO SONG" : "NOW SHOWING").font(.caption.bold()).tracking(1.2).foregroundStyle(Color(red: 0.76, green: 0.94, blue: 0.38))
                            Text(title.isEmpty ? "Waiting for music" : title).font(.title2.bold()).foregroundStyle(.white)
                            Text(artist.isEmpty ? "Artist appears when a song is detected" : artist).font(.subheadline).foregroundStyle(.white.opacity(0.7))
                            if !artworkURL.isEmpty, let image = UIImage(contentsOfFile: artworkURL) {
                                Image(uiImage: image).resizable().scaledToFit().frame(maxWidth: 180).clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                            Divider().overlay(.white.opacity(0.2))
                            Text(lyrics.isEmpty ? "Synchronized lyrics will appear here when available." : lyrics)
                                .font(.system(size: 16, weight: .semibold, design: .rounded)).foregroundStyle(.white).fixedSize(horizontal: false, vertical: true)
                            if !status.isEmpty { Text(status).font(.caption).foregroundStyle(Color(red: 0.76, green: 0.94, blue: 0.38)) }
                        }.padding(18).frame(maxWidth: .infinity, alignment: .leading)
                            .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 20))
                        Text("Spotify playback detection requires the Spotify app and your authorization. Identify Nearby Music uses the iPhone microphone only after you tap it.")
                            .font(.footnote).foregroundStyle(.white.opacity(0.65))
                    }.padding(20)
                }
            }.toolbar(.hidden, for: .navigationBar)
        }
        .onAppear {
            spotify.onTrack = { artist, title, imageData in
                self.artist = artist
                self.title = title
                self.album = ""
                self.artworkURL = BlissSharedStore.saveArtwork(imageData)
                Task { await findLyrics() }
            }
            recognizer.onMatch = { artist, title, album in
                self.artist = artist
                self.title = title
                self.album = album
                Task { await findLyrics() }
            }
        }
    }

    private func findLyrics() async {
        var components = URLComponents(string: "https://bliss-lyrics.ketly6016.workers.dev/api/lyrics")!
        components.queryItems = [
            URLQueryItem(name: "track", value: title),
            URLQueryItem(name: "artist", value: artist),
            URLQueryItem(name: "album", value: album)
        ]
        do {
            let (data, response) = try await URLSession.shared.data(from: components.url!)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                status = "Lyrics source did not return a match."
                return
            }
            let result = try JSONDecoder().decode(LyricsResponse.self, from: data)
            guard result.found else {
                status = result.message ?? "No lyrics found for this song."
                return
            }
            let raw = result.syncedLyrics ?? result.plainLyrics ?? ""
            lyrics = raw.split(separator: "\n").map {
                String($0).replacingOccurrences(of: "^\\[[^]]+\\]\\s*", with: "", options: .regularExpression)
            }.joined(separator: "\n")
            album = result.album ?? album
            source = "LRCLIB"
            status = lyrics.isEmpty ? "Song identified; lyrics are not available." : "Lyrics loaded from LRCLIB."
            saveAndPublish()
        } catch {
            status = "Could not load lyrics: \(error.localizedDescription)"
        }
    }

    private func saveAndPublish() {
        let item = NowPlaying(artist: artist, title: title, album: album, artworkURL: artworkURL,
                              lyrics: lyrics.split(separator: "\n").map(String.init), source: source, updatedAt: .now)
        BlissSharedStore.save(item)
        WidgetCenter.shared.reloadAllTimelines()
        LiveActivityManager.start(item: item)
    }
}

private struct LyricsResponse: Decodable {
    let found: Bool
    let message: String?
    let album: String?
    let syncedLyrics: String?
    let plainLyrics: String?
}
