// SPDX-License-Identifier: Apache-2.0
import Hummingbird

/// A basic request context that decodes and encodes `application/json` with Swift-JSON.
///
/// Equivalent to Hummingbird's `BasicRequestContext` with ``JSONHummingbirdCoder``
/// using default limits. If you need your own codec limits or more context
/// state, declare your own context and return a configured coder:
///
/// ```swift
/// struct AppContext: RequestContext {
///     var coreContext: CoreRequestContextStorage
///     init(source: ApplicationRequestContextSource) { coreContext = .init(source: source) }
///     var requestDecoder: JSONHummingbirdCoder { .init(codec: AppCodec.shared) }
///     var responseEncoder: JSONHummingbirdCoder { .init(codec: AppCodec.shared) }
/// }
/// ```
public struct JSONHummingbirdRequestContext: RequestContext {
    public var coreContext: CoreRequestContextStorage

    public init(source: ApplicationRequestContextSource) {
        self.coreContext = .init(source: source)
    }

    /// Swift-JSON request decoder with default limits.
    public var requestDecoder: JSONHummingbirdCoder { .init() }
    /// Swift-JSON response encoder with default limits.
    public var responseEncoder: JSONHummingbirdCoder { .init() }
}
