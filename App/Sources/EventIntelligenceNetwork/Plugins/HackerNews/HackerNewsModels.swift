import Foundation

public struct HackerNewsItem: Codable, Hashable, Identifiable, Sendable {
    public let id: Int
    public let title: String?
    public let url: String?
    public let by: String?
    public let score: Int?
    public let time: Int?
    public let descendants: Int?
    public let type: String?

    public init(
        id: Int,
        title: String? = nil,
        url: String? = nil,
        by: String? = nil,
        score: Int? = nil,
        time: Int? = nil,
        descendants: Int? = nil,
        type: String? = nil
    ) {
        self.id = id
        self.title = title
        self.url = url
        self.by = by
        self.score = score
        self.time = time
        self.descendants = descendants
        self.type = type
    }
}

public extension HackerNewsItem {
    var displayTitle: String {
        guard let title = title?.trimmingCharacters(in: .whitespacesAndNewlines), !title.isEmpty else {
            return "Untitled Hacker News story #\(id)"
        }
        return title
    }

    var externalURL: URL? {
        guard let url = url?.trimmingCharacters(in: .whitespacesAndNewlines), !url.isEmpty else {
            return nil
        }
        return URL(string: url)
    }

    var discussionURL: URL {
        URL(string: "https://news.ycombinator.com/item?id=\(id)")!
    }

    var bestSourceURL: URL {
        externalURL ?? discussionURL
    }

    var storyDate: Date? {
        guard let time else {
            return nil
        }
        return Date(timeIntervalSince1970: TimeInterval(time))
    }

    static func stableUUID(itemID: Int, salt: Int = 0) -> UUID {
        let itemPart = UInt64(truncatingIfNeeded: itemID) & 0x0000_0000_ffff_ffff
        let saltPart = (UInt64(truncatingIfNeeded: salt) & 0x0000_ffff) << 32
        let value = saltPart | itemPart
        let hex = String(value, radix: 16)
        let padded = String(repeating: "0", count: max(0, 12 - hex.count)) + String(hex.suffix(12))
        return UUID(uuidString: "00000000-0000-4000-8000-\(padded)")!
    }
}
