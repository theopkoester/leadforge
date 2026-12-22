import Foundation

enum APIDateDecoding {
    static func decodeDate(from decoder: Decoder) throws -> Date {
        guard let date = try decodeOptionalDate(from: decoder) else {
            let container = try decoder.singleValueContainer()
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Missing or empty date value"
            )
        }
        return date
    }

    static func decodeOptionalDate(from decoder: Decoder) throws -> Date? {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            return nil
        }

        let value = try container.decode(String.self).trimmingCharacters(in: .whitespacesAndNewlines)
        if value.isEmpty {
            return nil
        }

        let withFractional = ISO8601DateFormatter()
        withFractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = withFractional.date(from: value) {
            return date
        }

        let standard = ISO8601DateFormatter()
        standard.formatOptions = [.withInternetDateTime]
        if let date = standard.date(from: value) {
            return date
        }

        throw DecodingError.dataCorruptedError(
            in: container,
            debugDescription: "Unrecognized date format: \(value)"
        )
    }

    static func decodeOptionalDate<K: CodingKey>(
        _ container: KeyedDecodingContainer<K>,
        forKey key: K
    ) throws -> Date? {
        guard container.contains(key) else { return nil }
        if try container.decodeNil(forKey: key) {
            return nil
        }
        return try decodeOptionalDate(from: container.superDecoder(forKey: key))
    }
}
