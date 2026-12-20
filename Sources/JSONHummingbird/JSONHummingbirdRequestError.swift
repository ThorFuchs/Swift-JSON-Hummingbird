// SPDX-License-Identifier: Apache-2.0
import Hummingbird
import JSON

/// A request body that Swift-JSON rejected, answered with a 4xx status.
///
/// ``HummingbirdCore/Request/parseExactJSON(context:using:)`` and ``JSONHummingbirdCoder`` throw
/// this error instead of Swift-JSON's `JSONFailure`. Because it is an
/// `HTTPResponseError`, Hummingbird turns it into a proper client error instead
/// of `500 Internal Server Error`:
///
/// | Cause | Status |
/// |---|---|
/// | Body larger than the parser's `inputBytes` limit | `413 Content Too Large` |
/// | The configured limits themselves are invalid | `500 Internal Server Error` |
/// | Anything else: syntax, invalid UTF-8, duplicate keys, other limits | `400 Bad Request` |
///
/// A body larger than the context's `maxUploadSize` never reaches Swift-JSON;
/// Hummingbird rejects it with `413` itself.
///
/// The response body has Hummingbird's `HTTPError` shape,
/// `{"error":{"message":"Invalid JSON request body (duplicateKey)."}}`.
/// The message names the failure code, never the request content.
///
/// To apply your own policy, catch the error and inspect ``failure``:
///
/// ```swift
/// do {
///     let value = try await request.parseExactJSON(context: context)
/// } catch let error as JSONHummingbirdRequestError where error.failure.category == .resource {
///     throw HTTPError(.tooManyRequests)
/// }
/// ```
public struct JSONHummingbirdRequestError: HTTPResponseError, Equatable, Sendable {
    /// The Swift-JSON failure that rejected the body.
    public let failure: JSONFailure

    /// Wraps a Swift-JSON failure raised while reading a request body.
    /// - Parameter failure: The failure Swift-JSON threw.
    public init(_ failure: JSONFailure) {
        self.failure = failure
    }

    /// The HTTP status Hummingbird answers with: 413, 500 or 400, as in the table above.
    public var status: HTTPResponse.Status {
        switch failure.category {
        case .configuration:
            return .internalServerError
        case .resource where failure.resource?.metric == .inputBytes:
            return .contentTooLarge
        default:
            return .badRequest
        }
    }

    /// A message that is safe to show to the client. It never contains request content.
    public var reason: String {
        switch failure.category {
        case .configuration:
            return "Invalid JSON limits configuration."
        case .resource:
            let metric = failure.resource.map { " (\($0.metric.rawValue))" } ?? ""
            return "JSON request body exceeds a limit\(metric)."
        default:
            return "Invalid JSON request body (\(failure.code.rawValue))."
        }
    }

    /// A stable identifier for logs and metrics, `json.<category>.<code>`,
    /// for example `json.syntax.duplicateKey`.
    public var identifier: String {
        "json.\(failure.category.rawValue).\(failure.code.rawValue)"
    }

    /// Builds the error response: ``status`` with `{"error":{"message":…}}` holding ``reason``.
    ///
    /// Hummingbird calls this when the error leaves a handler. The body is
    /// written by the context's response encoder, as for Hummingbird's `HTTPError`.
    /// - Parameters:
    ///   - request: The request being answered.
    ///   - context: The request context whose response encoder writes the body.
    /// - Returns: The error response.
    /// - Throws: Errors from the context's response encoder.
    public func response(from request: Request, context: some RequestContext) throws -> Response {
        try HTTPError(status, message: reason).response(from: request, context: context)
    }
}

extension JSONHummingbirdRequestError {
    /// Runs `body` and wraps a `JSONFailure` it throws; cancellation and other errors
    /// pass through unchanged, so a cancelled task never answers 400.
    static func wrapping<T>(_ body: () throws -> T) throws -> T {
        do {
            return try body()
        } catch let failure as JSONFailure where !failure.isCancellation {
            throw JSONHummingbirdRequestError(failure)
        }
    }
}
