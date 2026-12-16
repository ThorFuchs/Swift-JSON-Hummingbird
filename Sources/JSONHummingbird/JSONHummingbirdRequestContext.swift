// SPDX-License-Identifier: Apache-2.0
import Hummingbird

/// A ready-made request context that reads and writes JSON with Swift-JSON.
///
/// It is Hummingbird's `BasicRequestContext` with ``JSONHummingbirdCoder`` as
/// request decoder and response encoder, using the default codec:
///
/// ```swift
/// let router = Router(context: JSONHummingbirdRequestContext.self)
/// router.post("items") { request, context -> Item in
///     try await request.decode(as: Item.self, context: context)
/// }
/// ```
///
/// To use your own limits, or to store more per-request state such as an
/// authenticated user, declare your own context and return a configured coder:
///
/// ```swift
/// struct AppContext: RequestContext {
///     static let codec = JSONHummingbirdCodec(parsing: .init(limits: .balanced))
///     var coreContext: CoreRequestContextStorage
///     init(source: ApplicationRequestContextSource) { coreContext = .init(source: source) }
///     var requestDecoder: JSONHummingbirdCoder { .init(codec: Self.codec) }
///     var responseEncoder: JSONHummingbirdCoder { .init(codec: Self.codec) }
/// }
/// ```
public struct JSONHummingbirdRequestContext: RequestContext {
    /// Hummingbird's per-request storage: logger, route parameters and endpoint path.
    public var coreContext: CoreRequestContextStorage

    /// Creates the context for one request. Hummingbird calls this; you don't need to.
    /// - Parameter source: What Hummingbird knows about the connection, such as its logger.
    public init(source: ApplicationRequestContextSource) {
        self.coreContext = .init(source: source)
    }

    /// Decodes request bodies with Swift-JSON's default settings.
    public var requestDecoder: JSONHummingbirdCoder { .init() }
    /// Encodes responses with Swift-JSON's default settings.
    public var responseEncoder: JSONHummingbirdCoder { .init() }
}
