// SPDX-License-Identifier: Apache-2.0
import Foundation
import Hummingbird
import JSON

/// Opt-in Hummingbird 2 request decoder and response encoder for `application/json`.
///
/// Use it as the `requestDecoder` and `responseEncoder` of your request context,
/// or use ``JSONHummingbirdRequestContext``. Handlers then decode and return
/// `Codable` models as usual. For exact untyped JSON, prefer
/// `Request.parseExactJSON(context:using:)` and ``JSONHummingbirdResponse``:
/// neither passes through arbitrary Swift value representations.
public struct JSONHummingbirdCoder: RequestDecoder, ResponseEncoder, Sendable {
    /// Immutable exact codec and model strategies reused with independent call state.
    public let codec: JSONHummingbirdCodec

    /// Creates an opt-in coder with explicit codec policies.
    /// - Parameter codec: Parsing, writing and typed conversion configuration.
    public init(codec: JSONHummingbirdCodec = .init()) {
        self.codec = codec
    }

    /// Collects the body up to the context's `maxUploadSize`, then projects it to the requested model.
    /// - Parameters:
    ///   - type: Requested type defining the model's representable domain.
    ///   - request: The request whose complete body is decoded.
    ///   - context: Supplies Hummingbird's body size limit (`maxUploadSize`, 413 when exceeded).
    /// - Returns: The requested model under the codec's explicit strategies.
    /// - Throws: ``JSONHummingbirdRequestError`` when Swift-JSON rejects the body, `DecodingError`
    ///   when it does not fit `Model` (Hummingbird answers both with 4xx), or `CancellationError`.
    public func decode<Model: Decodable>(
        _ type: Model.Type,
        from request: Request,
        context: some RequestContext
    ) async throws -> Model {
        let buffer = try await request.body.collect(upTo: context.maxUploadSize)
        try Task.checkCancellation()
        return try JSONHummingbirdRequestError.wrapping { try codec.decode(type, from: buffer) }
    }

    /// Serializes the model completely before building a `200 OK` JSON response.
    /// - Parameters:
    ///   - value: The model to encode through the native JSON value encoder.
    ///   - request: The request that produced the value; not read.
    ///   - context: Hummingbird request context; not read.
    /// - Returns: A complete response with `application/json; charset=utf-8`.
    /// - Throws: Model/callback, resource, writing or cancellation failures.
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
