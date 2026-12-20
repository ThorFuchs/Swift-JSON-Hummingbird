// SPDX-License-Identifier: Apache-2.0
import Foundation
import Hummingbird
import JSON

/// Hummingbird's JSON request decoder and response encoder, backed by Swift-JSON.
///
/// Hummingbird asks the request context for a `requestDecoder` when a handler
/// calls `request.decode(as:context:)`, and for a `responseEncoder` when a
/// handler returns a `ResponseEncodable` value. Return a `JSONHummingbirdCoder`
/// from both to route all `Codable` JSON through Swift-JSON:
///
/// ```swift
/// struct AppContext: RequestContext {
///     var coreContext: CoreRequestContextStorage
///     init(source: ApplicationRequestContextSource) { coreContext = .init(source: source) }
///     var requestDecoder: JSONHummingbirdCoder { .init() }
///     var responseEncoder: JSONHummingbirdCoder { .init() }
/// }
/// ```
///
/// ``JSONHummingbirdRequestContext`` is a ready-made context that does exactly this.
///
/// For routes that must keep numbers and keys exactly as sent, skip `Codable`
/// and use ``HummingbirdCore/Request/parseExactJSON(context:using:)`` with ``JSONHummingbirdResponse``.
public struct JSONHummingbirdCoder: RequestDecoder, ResponseEncoder, Sendable {
    /// The parsing, writing and `Codable` settings this coder uses.
    public let codec: JSONHummingbirdCodec

    /// Creates a coder.
    /// - Parameter codec: The Swift-JSON settings to use. The default uses balanced limits and ISO-8601 dates.
    public init(codec: JSONHummingbirdCodec = .init()) {
        self.codec = codec
    }

    /// Reads the complete request body and decodes it into a model.
    ///
    /// Hummingbird calls this from `request.decode(as:context:)`. The body is
    /// collected up to the context's `maxUploadSize`; a larger body is answered
    /// by Hummingbird with `413 Content Too Large`.
    ///
    /// - Parameters:
    ///   - type: The model type. It decides which values fit.
    ///   - request: The request to read.
    ///   - context: The request context; its `maxUploadSize` limits the body.
    /// - Returns: The decoded model.
    /// - Throws: ``JSONHummingbirdRequestError`` when Swift-JSON rejects the body
    ///   (400 or 413), `DecodingError` when it does not fit `Model` (Hummingbird
    ///   answers 400), Hummingbird's body errors, or `JSONFailure.cancelled`.
    public func decode<Model: Decodable>(
        _ type: Model.Type,
        from request: Request,
        context: some RequestContext
    ) async throws -> Model {
        let buffer = try await request.body.collect(upTo: context.maxUploadSize)
        try Task.checkCancellation()
        return try JSONHummingbirdRequestError.wrapping { try codec.decode(type, from: buffer) }
    }

    /// Encodes a value as a `200 OK` JSON response.
    ///
    /// The whole body is written before the response is created, so a failure
    /// never produces a half-written response. The response has
    /// `Content-Type: application/json; charset=utf-8` and a `Content-Length`.
    ///
    /// - Parameters:
    ///   - value: The value a handler returned.
    ///   - request: The request being answered. Not read.
    ///   - context: The request context. Not read.
    /// - Returns: The complete response.
    /// - Throws: `EncodingError`, `JSONFailure` when a limit is exceeded, or `JSONFailure.cancelled`.
    public func encode(_ value: some Encodable, from request: Request, context: some RequestContext) throws -> Response {
        let bytes = try codec.encode(value)
        try Task.checkCancellation()
        return Response.json(bytes)
    }
}

extension Response {
    /// A `200 OK` response carrying complete JSON bytes.
    static func json(_ bytes: Data) -> Response {
        Response(
            status: .ok,
            headers: [.contentType: "application/json; charset=utf-8", .contentLength: String(bytes.count)],
            body: .init(byteBuffer: ByteBuffer(bytes: bytes))
        )
    }
}
