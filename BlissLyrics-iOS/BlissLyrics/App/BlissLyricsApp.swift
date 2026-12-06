import SwiftUI
import WidgetKit
import UIKit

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
    @State private var status = "Connect Spotify once. Bliss Lyrics will follow playback automatically."

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.055, green: 0.075, blue: 0.065).ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("BLISS LYRICS").font(.system(size: 13, weight: .black, design: .rounded)).tracking(2).foregroundStyle(Color(red: 0.76, green: 0.94, blue: 0.38))
                            Text("Your music.\nAutomatically.").font(.system(size: 34, weight: .bold, design: .rounded)).foregroundStyle(.white)
                            Text("Connect once. Play music in Spotify. Bliss Lyrics follows each new track.")
                                .font(.subheadline).foregroundStyle(.white.opacity(0.68))
                        }
                        Button {
                            spotify.connect()
                        } label: {
                            Label(spotify.isConnected ? "Spotify Connected" : "Connect Spotify", systemImage: "music.note")
                                .font(.headline.bold()).frame(maxWidth: .infinity).padding(.vertical, 16)
                                .background(Color(red: 0.76, green: 0.94, blue: 0.38), in: RoundedRectangle(cornerRadius: 15)).foregroundStyle(.black)
                        }
                        Text(spotify.status).font(.footnote).foregroundStyle(Color(red: 0.76, green: 0.94, blue: 0.38))
                        VStack(alignment: .leading, spacing: 12) {
                            Text(title.isEmpty ? "NOW SHOWING" : "NOW SHOWING").font(.caption.bold()).tracking(1.2).foregroundStyle(Color(red: 0.76, green: 0.94, blue: 0.38))
                            if !artworkURL.isEmpty, let image = UIImage(contentsOfFile: artworkURL) {
                                Image(uiImage: image).resizable().scaledToFill()
                                    .frame(maxWidth: .infinity).frame(height: 240).clipped()
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                            } else {
                                RoundedRectangle(cornerRadius: 16).fill(.white.opacity(0.06))
                                    .frame(height: 180).overlay {
                                        Image(systemName: "music.note").font(.system(size: 48)).foregroundStyle(.white.opacity(0.25))
                                    }
                            }
                            Text(title.isEmpty ? "Waiting for Spotify playback" : title)
                                .font(.title2.bold()).foregroundStyle(.white)
                            Text(artist.isEmpty ? "Your artist will appear here automatically." : artist)
                                .font(.subheadline).foregroundStyle(.white.opacity(0.7))
                            if !album.isEmpty {
                                Text(album).font(.caption).foregroundStyle(.white.opacity(0.5))
                            }
                            Divider().overlay(.white.opacity(0.2))
                            Text(lyrics.isEmpty ? "Lyrics will appear here when a matching entry is available." : lyrics)
                                .font(.system(size: 16, weight: .semibold, design: .rounded)).foregroundStyle(.white).fixedSize(horizontal: false, vertical: true)
                            if !status.isEmpty { Text(status).font(.caption).foregroundStyle(Color(red: 0.76, green: 0.94, blue: 0.38)) }
                        }.padding(18).frame(maxWidth: .infinity, alignment: .leading)
                            .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 20))
                        Text("Bliss Lyrics detects Spotify track changes after you authorize the connection. The Spotify app must be installed. Lyrics availability depends on the catalogue.")
                            .font(.footnote).foregroundStyle(.white.opacity(0.6))
                    }.padding(20)
                }
            }.toolbar(.hidden, for: .navigationBar)
        }
        .onAppear {
            spotify.onTrack = { artist, title, imageData in
                self.artist = artist
                self.title = title
                self.album = ""
                self.lyrics = ""
                self.source = "Not identified"
                self.artworkURL = BlissSharedStore.saveArtwork(imageData)
                self.status = "New track detected. Looking up available lyrics…"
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
                status = "Track detected. Lyrics source did not return a match."
                saveAndPublish()
                return
            }
            let result = try JSONDecoder().decode(LyricsResponse.self, from: data)
            let raw = result.found ? (result.syncedLyrics ?? result.plainLyrics ?? "") : ""
            lyrics = raw.split(separator: "\n").map {
                String($0).replacingOccurrences(of: "^\\[[^]]+\\]\\s*", with: "", options: .regularExpression)
            }.joined(separator: "\n")
            album = result.album ?? album
            source = "LRCLIB"
            status = lyrics.isEmpty ? (result.message ?? "Track detected; lyrics are not available.") : "Track detected. Lyrics entry found."
            saveAndPublish()
        } catch {
            status = "Track detected. Could not load lyrics: \(error.localizedDescription)"
            saveAndPublish()
        }
    }

    private func saveAndPublish() {
        let item = NowPlaying(artist: artist, title: title, album: album, artworkURL: artworkURL,
                              lyrics: lyrics.split(separator: "\n").map(String.init), source: source, updatedAt: .now)
        BlissSharedStore.save(item)
        WidgetCenter.shared.reloadAllTimelines()
        Task { await LiveActivityManager.publish(item: item) }
    }
}

private struct LyricsResponse: Decodable {
    let found: Bool
    let message: String?
    let album: String?
    let syncedLyrics: String?
    let plainLyrics: String?
}
