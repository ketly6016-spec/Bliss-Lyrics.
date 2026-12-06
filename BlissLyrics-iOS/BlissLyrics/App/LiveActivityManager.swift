import ActivityKit
import Foundation

@MainActor
enum LiveActivityManager {
    static func publish(item: NowPlaying) async {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let state = BlissLyricsActivityAttributes.ContentState(
            currentLine: item.lyrics.first ?? "Now playing",
            nextLine: item.lyrics.dropFirst().first ?? ""
        )
        let content = ActivityContent(state: state, staleDate: Date().addingTimeInterval(60 * 60))
        let activities = Activity<BlissLyricsActivityAttributes>.activities

        if let current = activities.first(where: {
            $0.attributes.title == item.title && $0.attributes.artist == item.artist
        }) {
            await current.update(content)
            for old in activities where old.id != current.id {
                await old.end(nil, dismissalPolicy: .immediate)
            }
            return
        }

        for old in activities {
            await old.end(nil, dismissalPolicy: .immediate)
        }

        let attributes = BlissLyricsActivityAttributes(artist: item.artist, title: item.title)
        do {
            _ = try Activity.request(attributes: attributes, content: content, pushType: nil)
        } catch {
            // The Home Screen widget remains available when Live Activities are disabled.
        }
    }
}
