// SPDX-License-Identifier: Apache-2.0
import Hummingbird
import JSON

public extension Request {
    /// Reads the complete body and parses it as an exact JSON value.
    ///
    /// Use it for routes that must not lose precision: no `Codable`, no `Double`,
    /// no Foundation JSON. It works with every request context.
    ///
    /// ```swift
    /// router.post("orders") { request, context -> JSONHummingbirdResponse in
    ///     let order = try await request.parseExactJSON(context: context)
    ///     let total = order.objectValue?["total"]   // e.g. exactly 19.99, not a Double
    ///     return JSONHummingbirdResponse(order)
    /// }
    /// ```
    ///
    /// The body is collected up to the context's `maxUploadSize` (Hummingbird
    /// answers a larger one with `413`), then parsed under the codec's own limits.
    /// Nothing is logged.
    ///
    /// - Parameters:
    ///   - context: The request context; its `maxUploadSize` limits the body.
    ///   - codec: The parsing settings. The default uses balanced limits.
    /// - Returns: The body as a `JSON` value, with every number and key exactly as sent.
    /// - Throws: ``JSONHummingbirdRequestError`` when Swift-JSON rejects the body
    ///   (400 or 413), Hummingbird's body errors, or `JSONFailure.cancelled`.
    func parseExactJSON(
        context: some RequestContext,
        using codec: JSONHummingbirdCodec = .init()
    ) async throws -> JSON {
        try Task.checkCancellation()
        let buffer = try await body.collect(upTo: context.maxUploadSize)
        try Task.checkCancellation()
        return try JSONHummingbirdRequestError.wrapping { try codec.parse(buffer) }
    }
}
