import SwiftUI
import WidgetKit

struct Entry: TimelineEntry {
    let date: Date
    let data: WidgetData?
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry {
        Entry(date: .now, data: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(Entry(date: .now, data: WidgetData.read()))
    }

    /// The app reloads the timeline when the data changes.
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        completion(Timeline(entries: [Entry(date: .now, data: WidgetData.read())], policy: .never))
    }
}

struct ExampleWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: Entry

    private var homeURL: URL? {
        (Bundle.main.object(forInfoDictionaryKey: "AppURLScheme") as? String)
            .flatMap { URL(string: "\($0)://home") }
    }

    var body: some View {
        Group {
            if family == .accessoryCircular {
                Image(systemName: "house")
            } else if let headline = entry.data?.headline {
                Text(verbatim: headline).font(.headline)
            } else {
                Text("Open the app")
            }
        }
        .environment(\.locale, AppLanguage.locale(
            for: WidgetData.sharedDefaults?.string(forKey: AppLanguage.key) ?? ""))
        .containerBackground(.background, for: .widget)
        .widgetURL(homeURL)
    }
}

@main
struct ExampleWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ExampleWidget", provider: Provider()) { entry in
            ExampleWidgetView(entry: entry)
        }
        .configurationDisplayName("Example")
        .description("Shows your latest data.")
        // Home screen and lock screen.
        .supportedFamilies([.systemSmall, .accessoryRectangular, .accessoryCircular])
    }
}
