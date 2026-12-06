import SwiftUI
import WidgetKit

@main
struct BlissLyricsApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

struct ContentView: View {
    @State private var artist = ""
    @State private var title = ""
    @State private var album = ""
    @State private var lyrics = ""
    @State private var artworkURL = ""
    @State private var source = "Not identified"
    @State private var status = "Tap Identify Song and allow microphone access."
    @State private var busy = false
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
                            Task { await recognizer.identify() }
                        } label: {
                            Label(recognizer.isListening ? "Listening…" : "Identify Song", systemImage: "waveform")
                                .font(.headline.bold()).frame(maxWidth: .infinity).padding(.vertical, 16)
                                .background(Color(red: 0.76, green: 0.94, blue: 0.38), in: RoundedRectangle(cornerRadius: 15)).foregroundStyle(.black)
                        }.disabled(recognizer.isListening)
                        Text(recognizer.status).font(.footnote).foregroundStyle(Color(red: 0.76, green: 0.94, blue: 0.38))
                        VStack(alignment: .leading, spacing: 10) {
                            Text(title.isEmpty ? "NO SONG YET" : title.uppercased()).font(.title2.bold()).foregroundStyle(.white)
                            Text(artist.isEmpty ? "Artist appears after recognition" : artist).font(.subheadline).foregroundStyle(.white.opacity(0.7))
                            if !album.isEmpty { Text(album).font(.caption).foregroundStyle(.white.opacity(0.5)) }
                            Divider().overlay(.white.opacity(0.2))
                            Text(lyrics.isEmpty ? "Your lyrics will appear here after a song is identified." : lyrics)
                                .font(.system(size: 16, weight: .semibold, design: .rounded)).foregroundStyle(.white).fixedSize(horizontal: false, vertical: true)
                            if !status.isEmpty { Text(status).font(.caption).foregroundStyle(Color(red: 0.76, green: 0.94, blue: 0.38)) }
                        }.padding(18).frame(maxWidth: .infinity, alignment: .leading)
                            .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 20))
                        Text("HOW IT WORKS").font(.caption.bold()).tracking(1.3).foregroundStyle(.white.opacity(0.5))
                        Text("Bliss Lyrics listens through the iPhone microphone only after you tap Identify Song. It can recognize music playing nearby, including music from another device’s speaker. It cannot directly read protected audio inside every streaming app, and recognition stops when a match is found or after 15 seconds.")
                            .font(.footnote).foregroundStyle(.white.opacity(0.65))
                    }.padding(20)
                }
            }.toolbar(.hidden, for: .navigationBar)
        }
        .onAppear {
            recognizer.onMatch = { artist, title, album in
                self.artist = artist
                self.title = title
                self.album = album
                Task { await findLyrics() }
            }
        }
    }

    private func findLyrics() async {
        busy = true
        defer { busy = false }
        var components = URLComponents(string: "https://bliss-lyrics.ketly6016.workers.dev/api/lyrics")!
        components.queryItems = [
            URLQueryItem(name: "track_name", value: title),
            URLQueryItem(name: "artist_name", value: artist)
        ]
        do {
            let (data, response) = try await URLSession.shared.data(from: components.url!)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                status = "Lyrics source did not return a match. Try manual search on the website."
                return
            }
            let result = try JSONDecoder().decode(LyricsResponse.self, from: data)
            let raw = result.syncedLyrics ?? result.plainLyrics ?? ""
            lyrics = raw.split(separator: "\n").map { String($0).replacingOccurrences(of: "^\\[[^]]+\\]\\s*", with: "", options: .regularExpression) }.joined(separator: "\n")
            album = result.albumName ?? album
            source = "LRCLIB"
            status = lyrics.isEmpty ? "Song identified; lyrics are not available in the catalog." : "Lyrics loaded from LRCLIB."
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
    let albumName: String?
    let syncedLyrics: String?
    let plainLyrics: String?
}
