import Foundation

enum APIConfiguration {
    /// Production LeadFinder API. Override for local dev with `LEADFINDER_API_BASE_URL`
    /// (e.g. `http://127.0.0.1:8010/api/v1`).
    static let baseURL: URL = {
        if let override = ProcessInfo.processInfo.environment["LEADFINDER_API_BASE_URL"],
           let url = URL(string: override) {
            return url
        }
        return URL(string: "https://leadfinder.koesterventures.com/api/v1")!
    }()

    static let defaultPageSize: Int = 100
    static let searchPollInterval: TimeInterval = 1.0
}
