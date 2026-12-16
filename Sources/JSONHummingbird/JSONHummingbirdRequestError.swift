// SPDX-License-Identifier: Apache-2.0
import Hummingbird
import JSON

/// A request body that Swift-JSON rejected, with the HTTP status Hummingbird should answer.
///
/// `Request.parseExactJSON(context:using:)` and ``JSONHummingbirdCoder`` throw this
/// error instead of a bare `JSONFailure`, so Hummingbird's error handling answers a
/// client mistake with a 4xx status, as it does for its default `JSONDecoder`:
///
/// - `413 Content Too Large` when the body exceeds the parser's `inputBytes` limit,
/// - `500 Internal Server Error` when the configured limits themselves are invalid,
/// - `400 Bad Request` for every other rejection (syntax, invalid UTF-8,
///   duplicate keys, other parser limits, unrepresentable numbers).
///
/// A body larger than the context's `maxUploadSize` is rejected by Hummingbird
/// itself with `413` before Swift-JSON sees it.
///
/// The response body is `{"error":{"message":…}}` like Hummingbird's `HTTPError`;
/// the message names only the failure code, never the request body.
/// Inspect ``failure`` when your host needs its own error policy.
public struct JSONHummingbirdRequestError: HTTPResponseError, Equatable, Sendable {
    /// The Swift-JSON failure that rejected the request body.
    public let failure: JSONFailure

    /// Wraps a Swift-JSON failure raised while reading a request body.
    public init(_ failure: JSONFailure) {
        self.failure = failure
    }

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

    /// Client-safe message; contains no request bytes.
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

    /// Stable machine-readable identifier, for example `json.syntax.unexpectedToken`.
    public var identifier: String {
        "json.\(failure.category.rawValue).\(failure.code.rawValue)"
    }

    public func response(from request: Request, context: some RequestContext) throws -> Response {
        try HTTPError(status, message: reason).response(from: request, context: context)
    }
}

extension JSONHummingbirdRequestError {
    /// Runs `body` and wraps a `JSONFailure` it throws; other errors pass through unchanged.
    static func wrapping<T>(_ body: () throws -> T) throws -> T {
        do {
            return try body()
        } catch let failure as JSONFailure {
            throw JSONHummingbirdRequestError(failure)
        }
    }
}
