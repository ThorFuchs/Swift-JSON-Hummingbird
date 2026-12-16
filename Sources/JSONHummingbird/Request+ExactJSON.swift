// SPDX-License-Identifier: Apache-2.0
import Hummingbird
import JSON

public extension Request {
    /// Collects the request body up to the context's `maxUploadSize`, then
    /// parses one complete exact JSON value under the codec's independent limits.
    ///
    /// No input or error bodies are logged.
    /// - Parameters:
    ///   - context: Supplies Hummingbird's body size limit (`maxUploadSize`, 413 when exceeded).
    ///   - codec: Exact parser policy applied after body collection.
    /// - Returns: One complete exact value admitted by both transport and parser policies.
    /// - Throws: ``JSONHummingbirdRequestError`` when Swift-JSON rejects the body (an
    ///   `HTTPResponseError` with a 4xx status), Hummingbird's body errors, or `CancellationError`.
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
