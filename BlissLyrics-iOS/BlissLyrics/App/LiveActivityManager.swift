import ActivityKit
import Foundation

@MainActor
enum LiveActivityManager {
    static func start(item: NowPlaying) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let attributes = BlissLyricsActivityAttributes(artist: item.artist, title: item.title)
        let state = BlissLyricsActivityAttributes.ContentState(
            currentLine: item.lyrics.first ?? "Lyrics found",
            nextLine: item.lyrics.dropFirst().first ?? ""
        )
        let content = ActivityContent(state: state, staleDate: Date().addingTimeInterval(60 * 60))
        do {
            _ = try Activity.request(attributes: attributes, content: content, pushType: nil)
        } catch {
            // The app still updates its Home Screen widget if Live Activities are unavailable.
        }
    }

    static func update(item: NowPlaying) async {
        let state = BlissLyricsActivityAttributes.ContentState(
            currentLine: item.lyrics.first ?? "Lyrics found",
            nextLine: item.lyrics.dropFirst().first ?? ""
        )
        let content = ActivityContent(state: state, staleDate: Date().addingTimeInterval(60 * 60))
        for activity in Activity<BlissLyricsActivityAttributes>.activities {
            await activity.update(content)
        }
    }
}
