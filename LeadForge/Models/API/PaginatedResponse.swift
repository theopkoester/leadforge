import Foundation

struct PaginatedResponse<T: Decodable>: Decodable {
    let items: [T]
    let total: Int
    let page: Int
    let pageSize: Int
    let hasNextPage: Bool

    private enum CodingKeys: String, CodingKey {
        case items, total, page
        case pageSize = "page_size"
        case hasNextPage = "has_next_page"
    }
}

