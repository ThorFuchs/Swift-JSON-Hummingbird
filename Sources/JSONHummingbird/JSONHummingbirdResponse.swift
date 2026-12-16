// SPDX-License-Identifier: Apache-2.0
import Hummingbird
import JSON

/// Returns exact JSON over HTTP without an intermediate Foundation object graph.
public struct JSONHummingbirdResponse: ResponseGenerator, Sendable {
    /// Exact value owned by this response; no model projection is performed.
    public let value: JSON
    /// Writer policy used to prepare the complete response bytes.
    public let codec: JSONHummingbirdCodec

    /// Prepares an exact response; serialization occurs when Hummingbird asks for the response.
    /// - Parameters:
    ///   - value: Exact JSON value to return.
    ///   - codec: Complete-buffer serialization and cancellation policy.
    public init(_ value: JSON, codec: JSONHummingbirdCodec = .init()) {
        self.value = value
        self.codec = codec
    }

    /// Serializes completely and checks cancellation before building a `200 OK` JSON response.
    /// - Parameters:
    ///   - request: The request being answered; no request metadata is injected.
    ///   - context: Hummingbird request context; not read.
    /// - Returns: A complete response with `application/json; charset=utf-8`.
    /// - Throws: Writing/resource failures or cancellation before the response exists.
    public func response(from request: Request, context: some RequestContext) throws -> Response {
        try Task.checkCancellation()
        let bytes = try codec.serialize(value)
        try Task.checkCancellation()
        return Response.json(bytes)
    }
}
