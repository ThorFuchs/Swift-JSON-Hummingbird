// SPDX-License-Identifier: Apache-2.0
import Foundation
import Hummingbird
import JSON

/// The Swift-JSON settings an adapter uses to read and write JSON.
///
/// A codec bundles three independent configurations: how request bodies are
/// parsed, how responses are written, and how `Codable` models are converted.
/// Each has its own finite limits, so a large response cannot use up the budget
/// for parsing, and the other way round.
///
/// A codec is an immutable value. Create it once, for example as a static
/// property, and share it between requests and tasks.
///
/// ```swift
/// var limits = JSONLimits.balanced
/// limits[.inputBytes] = 64 * 1024
/// let codec = JSONHummingbirdCodec(parsing: .init(limits: limits))
/// ```
///
/// The codec does not implement a parser of its own. It calls Swift-JSON's
/// strict `JSONParser` and `JSONWriter`, and its `JSONValueDecoder` and
/// `JSONValueEncoder` for models.
///
/// ## Exact values and models
///
/// ``parse(_:)`` and ``serialize(_:)`` work on Swift-JSON's `JSON` value and
/// keep every number and key exactly as written. ``decode(_:from:userInfo:)``
/// and ``encode(_:userInfo:)`` go through `Codable`; there the Swift type
/// decides what fits. A value that does not fit the type, such as an integer
/// out of range or `1e400` for a `Double`, is a `DecodingError`, never a
/// silently changed value.
public struct JSONHummingbirdCodec: Sendable {
    /// The strict parser, configured with the parsing options from ``init(parsing:writing:coding:)``.
    public let parser: JSONParser
    /// The writer, configured with the writing options from ``init(parsing:writing:coding:)``.
    public let writer: JSONWriter
    /// Strategies, limits and default `userInfo` for `Codable` conversion.
    public let codingOptions: JSONCodingOptions

    /// Creates a codec.
    ///
    /// The defaults use Swift-JSON's balanced limits and ISO-8601 dates, like
    /// Hummingbird's default JSON coder. The ISO-8601 text is not guaranteed to
    /// be byte-for-byte identical to Foundation's `JSONEncoder` output.
    ///
    /// - Parameters:
    ///   - parsing: Limits and options for parsing a complete JSON document.
    ///   - writing: Limits and options for writing a complete JSON document.
    ///   - coding: `Date` and `Data` strategies, model limits and default `userInfo`.
    public init(
        parsing: JSONParsingOptions = .init(),
        writing: JSONWritingOptions = .init(),
        coding: JSONCodingOptions = .init(dateStrategy: .iso8601)
    ) {
        self.parser = JSONParser(options: parsing)
        self.writer = JSONWriter(options: writing)
        self.codingOptions = coding
    }

    /// Parses one complete JSON document into an exact value.
    ///
    /// - Parameter bytes: A complete UTF-8 JSON document.
    /// - Returns: The document as a `JSON` value, with every number and key exactly as written.
    /// - Throws: `JSONFailure` for invalid JSON, duplicate keys or an exceeded limit,
    ///   or `JSONFailure.cancelled` when the task is cancelled.
    public func parse(_ bytes: Data) throws -> JSON {
        try parser.parse(bytes)
    }

    /// Writes an exact value as a complete JSON document.
    ///
    /// The value is preserved, but its spelling may change: whitespace is not
    /// kept, and numbers use Swift-JSON's normalized spelling.
    ///
    /// - Parameter value: The value to write.
    /// - Returns: The complete UTF-8 document.
    /// - Throws: `JSONFailure` when a writing limit is exceeded, or `JSONFailure.cancelled`.
    public func serialize(_ value: JSON) throws -> Data {
        try writer.write(value)
    }

    /// Parses a document and decodes it into a `Decodable` model.
    ///
    /// The document is parsed exactly first; only then is it converted to `Model`.
    ///
    /// - Parameters:
    ///   - type: The model type. It decides which values fit.
    ///   - bytes: A complete UTF-8 JSON document.
    ///   - userInfo: Values for this call only. They override ``codingOptions``'s
    ///     `userInfo` entries with the same key.
    /// - Returns: The decoded model.
    /// - Throws: `JSONFailure` when parsing fails or a limit is exceeded,
    ///   `DecodingError` when the document does not fit `Model`, errors thrown
    ///   by the model's own `init(from:)`, or `JSONFailure.cancelled`.
    public func decode<Model: Decodable>(
        _ type: Model.Type,
        from bytes: Data,
        userInfo: [CodingUserInfoKey: any Sendable] = [:]
    ) throws -> Model {
        let root = try parse(bytes)
        return try JSONValueDecoder(options: codingOptions(merging: userInfo)).decode(type, from: root)
    }

    /// Encodes an `Encodable` model as a complete JSON document.
    ///
    /// - Parameters:
    ///   - model: The model to encode.
    ///   - userInfo: Values for this call only. They override ``codingOptions``'s
    ///     `userInfo` entries with the same key.
    /// - Returns: The complete UTF-8 document.
    /// - Throws: `EncodingError` for values JSON cannot represent (such as
    ///   `Double.infinity`), errors thrown by the model's own `encode(to:)`,
    ///   `JSONFailure` when a limit is exceeded, or `JSONFailure.cancelled`.
    public func encode<Model: Encodable>(
        _ model: Model,
        userInfo: [CodingUserInfoKey: any Sendable] = [:]
    ) throws -> Data {
        let value = try JSONValueEncoder(options: codingOptions(merging: userInfo)).encode(model)
        return try serialize(value)
    }

    private func codingOptions(merging requestInfo: [CodingUserInfoKey: any Sendable]) -> JSONCodingOptions {
        var adjusted = codingOptions
        adjusted.userInfo.merge(requestInfo) { _, incoming in incoming }
        return adjusted
    }
}

extension JSONHummingbirdCodec {
    /// Parses a collected request body.
    func parse(_ buffer: ByteBuffer) throws -> JSON {
        try parser.parse(Array(buffer.readableBytesView))
    }

    /// Decodes a collected request body; see ``decode(_:from:userInfo:)``.
    func decode<Model: Decodable>(_ type: Model.Type, from buffer: ByteBuffer) throws -> Model {
        let root = try parse(buffer)
        return try JSONValueDecoder(options: codingOptions).decode(type, from: root)
    }
}
