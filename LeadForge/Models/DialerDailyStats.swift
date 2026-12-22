import Foundation

struct DialerDailyStats: Equatable, Codable, Sendable {
    var day: String
    var timeZone: String
    var attempted: Int
    var reached: Int
    var interested: Int
    var remainingCount: Int
    var completedIDs: [String]
    var skippedIDs: [String]
    var completedOutcomes: [String: String]

    static let calendarTimeZoneIdentifier = "America/New_York"

    enum CodingKeys: String, CodingKey {
        case day, timeZone, attempted, reached, interested, remainingCount
        case completedIDs, skippedIDs, completedOutcomes
    }

    init(
        day: String,
        timeZone: String,
        attempted: Int,
        reached: Int,
        interested: Int,
        remainingCount: Int,
        completedIDs: [String],
        skippedIDs: [String],
        completedOutcomes: [String: String] = [:]
    ) {
        self.day = day
        self.timeZone = timeZone
        self.attempted = attempted
        self.reached = reached
        self.interested = interested
        self.remainingCount = remainingCount
        self.completedIDs = completedIDs
        self.skippedIDs = skippedIDs
        self.completedOutcomes = completedOutcomes
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        day = try container.decode(String.self, forKey: .day)
        timeZone = try container.decode(String.self, forKey: .timeZone)
        attempted = try container.decode(Int.self, forKey: .attempted)
        reached = try container.decode(Int.self, forKey: .reached)
        interested = try container.decode(Int.self, forKey: .interested)
        remainingCount = try container.decode(Int.self, forKey: .remainingCount)
        completedIDs = try container.decode([String].self, forKey: .completedIDs)
        skippedIDs = try container.decode([String].self, forKey: .skippedIDs)
        completedOutcomes = try container.decodeIfPresent([String: String].self, forKey: .completedOutcomes) ?? [:]
    }

    static func empty(day: String = DialerDailyStatsStore.todayKey()) -> DialerDailyStats {
        DialerDailyStats(
            day: day,
            timeZone: calendarTimeZoneIdentifier,
            attempted: 0,
            reached: 0,
            interested: 0,
            remainingCount: 0,
            completedIDs: [],
            skippedIDs: [],
            completedOutcomes: [:]
        )
    }
}

enum DialerDailyStatsStore {
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: DialerDailyStats.calendarTimeZoneIdentifier) ?? .current
        return calendar
    }

    static func todayKey(now: Date = Date()) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: now)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    static func fileURL() -> URL {
        if let override = ProcessInfo.processInfo.environment["LEADFORGE_DIALER_STATS_PATH"], !override.isEmpty {
            return URL(fileURLWithPath: override)
        }
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return support
            .appendingPathComponent("LeadForge", isDirectory: true)
            .appendingPathComponent("dialer-daily-stats.json")
    }

    static func loadStored() -> DialerDailyStats? {
        let url = fileURL()
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(DialerDailyStats.self, from: data)
    }

    static func load(now: Date = Date()) -> DialerDailyStats {
        let today = todayKey(now: now)
        guard let stored = loadStored(),
              stored.day == today,
              stored.timeZone == DialerDailyStats.calendarTimeZoneIdentifier else {
            return .empty(day: today)
        }
        return stored
    }

    static func save(_ stats: DialerDailyStats) {
        let url = fileURL()
        let directory = url.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(stats) else { return }
        try? data.write(to: url, options: .atomic)
    }
}
