import WidgetKit
import SwiftUI
import ActivityKit
import UIKit

struct BlissLyricsEntry: TimelineEntry {
    let date: Date
    let item: NowPlaying
}

struct BlissLyricsProvider: TimelineProvider {
    func placeholder(in context: Context) -> BlissLyricsEntry { .init(date: .now, item: .sample) }
    func getSnapshot(in context: Context, completion: @escaping (BlissLyricsEntry) -> Void) {
        completion(.init(date: .now, item: BlissSharedStore.load()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<BlissLyricsEntry>) -> Void) {
        completion(Timeline(entries: [.init(date: .now, item: BlissSharedStore.load())],
                            policy: .after(Date().addingTimeInterval(15 * 60))))
    }
}

struct BlissLyricsWidgetView: View {
    let entry: BlissLyricsEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("BLISS LYRICS")
                .font(.system(size: 10, weight: .black)).tracking(1.5)
                .foregroundStyle(Color(red: 0.76, green: 0.94, blue: 0.38))

            HStack(alignment: .center, spacing: 12) {
                if !entry.item.artworkURL.isEmpty,
                   let artwork = UIImage(contentsOfFile: entry.item.artworkURL) {
                    Image(uiImage: artwork).resizable().scaledToFill()
                        .frame(width: 76, height: 76).clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                } else {
                    RoundedRectangle(cornerRadius: 10).fill(.white.opacity(0.08))
                        .frame(width: 76, height: 76)
                        .overlay { Image(systemName: "music.note").font(.title).foregroundStyle(.white.opacity(0.35)) }
                }
                VStack(alignment: .leading, spacing: 5) {
                    Text(entry.item.title).font(.headline.bold()).foregroundStyle(.white).lineLimit(3)
                    Text(entry.item.artist).font(.caption).foregroundStyle(.white.opacity(0.7)).lineLimit(2)
                    if !entry.item.album.isEmpty {
                        Text(entry.item.album).font(.caption2).foregroundStyle(.white.opacity(0.5)).lineLimit(1)
                    }
                }
            }

            Divider().overlay(.white.opacity(0.2))
            if entry.item.lyrics.isEmpty {
                Text("Lyrics appear here when available.")
                    .font(.caption).foregroundStyle(.white.opacity(0.65)).lineLimit(2)
            } else {
                ForEach(Array(entry.item.lyrics.prefix(3).enumerated()), id: \.offset) { index, line in
                    Text(line)
                        .font(.system(size: index == 0 ? 14 : 12, weight: index == 0 ? .bold : .medium))
                        .foregroundStyle(.white.opacity(index == 0 ? 1 : 0.65)).lineLimit(2)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .containerBackground(Color(red: 0.07, green: 0.09, blue: 0.08), for: .widget)
        .widgetURL(URL(string: "blisslyrics://"))
    }
}

struct BlissLyricsWidget: Widget {
    let kind = "BlissLyricsWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: BlissLyricsProvider()) { entry in
            BlissLyricsWidgetView(entry: entry)
        }
        .configurationDisplayName("Bliss Lyrics")
        .description("Automatically shows the Spotify track, artwork and available lyrics.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

struct BlissLyricsLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: BlissLyricsActivityAttributes.self) { context in
            VStack(alignment: .leading, spacing: 5) {
                Text("BLISS LYRICS · \\(context.attributes.artist)")
                    .font(.caption.bold()).foregroundStyle(.secondary)
                Text(context.attributes.title).font(.headline.bold())
                Text(context.state.currentLine).font(.title3.bold()).lineLimit(2)
                if !context.state.nextLine.isEmpty {
                    Text(context.state.nextLine).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
                }
            }
            .padding()
            .activityBackgroundTint(Color(red: 0.07, green: 0.09, blue: 0.08))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.center) {
                    VStack(alignment: .leading) {
                        Text(context.attributes.title).font(.headline)
                        Text(context.state.currentLine).font(.subheadline).lineLimit(2)
                    }
                }
            } compactLeading: {
                Image(systemName: "music.note")
            } compactTrailing: {
                Text("BLISS").font(.caption2.bold())
            } minimal: {
                Image(systemName: "music.note")
            }
        }
    }
}

@main
struct BlissLyricsWidgetBundle: WidgetBundle {
    var body: some Widget {
        BlissLyricsWidget()
        BlissLyricsLiveActivity()
    }
}
