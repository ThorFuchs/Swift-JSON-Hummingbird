// SPDX-License-Identifier: Apache-2.0
import Foundation
import Hummingbird
import JSON

/// Exact JSON parsing and writing plus explicitly typed native Codable conversion.
///
/// This is an immutable, invocation-owned bridge, not a new JSON parser.
/// Parsing/writing use Swift-JSON's published strict codec and finite limits.
/// `Decodable` models can narrow the value domain: see the fidelity contract.
public struct JSONHummingbirdCodec: Sendable {
    /// Strict parser with the finite parsing policy selected at initialization.
    public let parser: JSONParser
    /// Complete-buffer writer with independent finite output/work limits.
    public let writer: JSONWriter
    /// Typed projection strategies and default metadata copied for each call.
    public let codingOptions: JSONCodingOptions

    /// Defaults to Swift-JSON resource profiles and explicit ISO-8601 date coding.
    /// Foundation JSONEncoder's ISO-8601 output is not promised to be byte-identical.
    /// - Parameters:
    ///   - parsing: Independent whole-document parsing limits and cancellation policy.
    ///   - writing: Independent complete-buffer serialization limits and policy.
    ///   - coding: Model projection, Date/Data strategies and default Sendable metadata.
    public init(
        parsing: JSONParsingOptions = .init(),
        writing: JSONWritingOptions = .init(),
        coding: JSONCodingOptions = .init(dateStrategy: .iso8601)
    ) {
        self.parser = JSONParser(options: parsing)
        self.writer = JSONWriter(options: writing)
        self.codingOptions = coding
    }

    /// Exact, complete JSON document parsing; no Codable model conversion.
    /// - Parameter bytes: One complete UTF-8 JSON document.
    /// - Returns: An exact JSON value retaining decimal mathematics and scalar key identity.
    /// - Throws: Native syntax, resource, configuration or cancellation failures.
    public func parse(_ bytes: Data) throws -> JSON {
        try parser.parse(bytes)
    }

    /// Exact output from a JSON value. Default number spelling is normalized.
    /// - Parameter value: The complete exact value to serialize.
    /// - Returns: A complete UTF-8 buffer; source whitespace/number spelling may normalize.
    /// - Throws: Native writing, resource, configuration or cancellation failures.
    public func serialize(_ value: JSON) throws -> Data {
        try writer.write(value)
    }

    /// Typed decode goes through the exact JSON tree; the requested Swift type
    /// determines whether numeric or key-domain projection is representable.
    /// - Parameters:
    ///   - type: Requested model type, which defines the representable value domain.
    ///   - bytes: One complete UTF-8 JSON document admitted before model conversion.
    ///   - userInfo: Per-call metadata overriding matching configured default keys.
    /// - Returns: The requested model under the configured coding strategies.
    /// - Throws: Parsing, model conversion, callback, resource or cancellation failures.
    public func decode<Model: Decodable>(
        _ type: Model.Type,
        from bytes: Data,
        userInfo: [CodingUserInfoKey: any Sendable] = [:]
    ) throws -> Model {
        let root = try parse(bytes)
        return try JSONValueDecoder(options: codingOptions(merging: userInfo)).decode(type, from: root)
    }

    /// Typed encode uses the native JSON value encoder, then the exact writer.
    /// - Parameters:
    ///   - model: A model whose encoded values must fit the configured native policies.
    ///   - userInfo: Per-call metadata overriding matching configured default keys.
    /// - Returns: A complete UTF-8 buffer after model encoding and serialization succeed.
    /// - Throws: Model/callback, writing, resource, configuration or cancellation failures.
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
    /// Parses a collected request body without first copying it into `Data`.
    func parse(_ buffer: ByteBuffer) throws -> JSON {
        try parser.parse(Array(buffer.readableBytesView))
    }

    /// Decodes a collected request body; see ``decode(_:from:userInfo:)``.
    func decode<Model: Decodable>(_ type: Model.Type, from buffer: ByteBuffer) throws -> Model {
        let root = try parse(buffer)
        return try JSONValueDecoder(options: codingOptions).decode(type, from: root)
    }
}
