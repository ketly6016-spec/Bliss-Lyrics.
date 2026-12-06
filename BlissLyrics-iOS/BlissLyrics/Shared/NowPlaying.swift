import Foundation
import ActivityKit

struct NowPlaying: Codable {
    var artist: String
    var title: String
    var album: String
    var artworkURL: String
    var lyrics: [String]
    var source: String
    var updatedAt: Date

    static let sample = NowPlaying(
        artist: "BLISS LYRICS",
        title: "Ready when you are",
        album: "Identify a song to begin",
        artworkURL: "",
        lyrics: ["Tap Identify Song in the app.", "Bliss Lyrics will search available lyrics."],
        source: "Getting started",
        updatedAt: .now
    )
}

enum BlissSharedStore {
    static let appGroup = "group.com.blisslyrics.shared"
    static let key = "nowPlaying.v1"

    static func save(_ item: NowPlaying) {
        guard let defaults = UserDefaults(suiteName: appGroup),
              let data = try? JSONEncoder().encode(item) else { return }
        defaults.set(data, forKey: key)
    }

    static func load() -> NowPlaying {
        guard let data = UserDefaults(suiteName: appGroup)?.data(forKey: key),
              let item = try? JSONDecoder().decode(NowPlaying.self, from: data) else { return .sample }
        return item
    }
}

struct BlissLyricsActivityAttributes: Codable, Hashable, ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var currentLine: String
        var nextLine: String
    }
    var artist: String
    var title: String
}
