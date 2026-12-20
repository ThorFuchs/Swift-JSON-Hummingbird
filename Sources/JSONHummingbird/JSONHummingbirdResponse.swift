// SPDX-License-Identifier: Apache-2.0
import Hummingbird
import JSON

/// A `200 OK` response that writes an exact JSON value.
///
/// Return it from a handler to send a Swift-JSON `JSON` value without going
/// through `Codable` or Foundation. Large integers, long decimals and Unicode
/// keys are written exactly.
///
/// ```swift
/// router.post("echo") { request, context -> JSONHummingbirdResponse in
///     JSONHummingbirdResponse(try await request.parseExactJSON(context: context))
/// }
/// ```
///
/// It works with every request context, including Hummingbird's `BasicRequestContext`.
public struct JSONHummingbirdResponse: ResponseGenerator, Sendable {
    /// The value to send.
    public let value: JSON
    /// The settings used to write ``value``.
    public let codec: JSONHummingbirdCodec

    /// Creates a response. The value is written when Hummingbird asks for the response.
    /// - Parameters:
    ///   - value: The value to send.
    ///   - codec: The settings used to write it, including the writing limits.
    public init(_ value: JSON, codec: JSONHummingbirdCodec = .init()) {
        self.value = value
        self.codec = codec
    }

    /// Writes the value and builds the response.
    ///
    /// The whole body is written before the response is created. The response has
    /// `Content-Type: application/json; charset=utf-8` and a `Content-Length`.
    /// - Parameters:
    ///   - request: The request being answered. Not read.
    ///   - context: The request context. Not read.
    /// - Returns: The complete response.
    /// - Throws: `JSONFailure` when a writing limit is exceeded, or `JSONFailure.cancelled`.
    public func response(from request: Request, context: some RequestContext) throws -> Response {
        try Task.checkCancellation()
        let bytes = try codec.serialize(value)
        try Task.checkCancellation()
        return Response.json(bytes)
    }
}
