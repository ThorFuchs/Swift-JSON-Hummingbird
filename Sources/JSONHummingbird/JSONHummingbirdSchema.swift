// SPDX-License-Identifier: Apache-2.0
import Foundation
import JSON
import JSONSchema
import Hummingbird

/// A compiled, immutable, offline Draft 2020-12 schema plan.
///
/// Compile once at application startup; validation of each JSON value owns
/// independent evaluation state and finite quota accounting.
public struct JSONHummingbirdSchema: Sendable {
    /// Immutable plan compiled through the public offline Swift-JSON interface.
    public let plan: CompiledJSONSchema
    /// Schema compilation/evaluation policy; each operation owns a separate meter.
    public let options: JSONSchemaOptions

    /// Compiles an already admitted document for independent later evaluations.
    /// - Parameters:
    ///   - document: Schema document prepared under its explicit admission policy.
    ///   - options: Compilation and evaluation policies, each with independent limits.
    /// - Throws: Native schema compilation, resource, configuration or cancellation failures.
    public init(document: JSONSchemaDocument, options: JSONSchemaOptions = .init()) throws {
        self.plan = try JSONSchemaCompiler(options: options).compile(document)
        self.options = options
    }

    /// Parses and admits the source under the engine's default balanced profiles.
    /// `options` controls compilation and evaluation, each with its own meter.
    /// For explicit admission limits, prepare a JSONSchemaDocument separately.
    /// - Parameters:
    ///   - source: Complete JSON schema text; no implicit external resource lookup occurs.
    ///   - options: Compilation/evaluation policy; does not override source/document admission limits.
    /// - Throws: Source syntax, document admission, compilation, resource or cancellation failures.
    public init(source: String, options: JSONSchemaOptions = .init()) throws {
        let raw = try JSONParser().parse(source)
        try self.init(document: JSONSchemaDocument(raw), options: options)
    }

    /// An ordinary false verdict is not an operational exception.
    /// - Parameter value: Exact instance to validate with independent evaluation state.
    /// - Returns: The public native validation result when evaluation completes.
    /// - Throws: Evaluation/resource/configuration/cancellation failures rather than a false verdict.
    public func validate(_ value: JSON) throws -> JSONValidationResult {
        try plan.validate(value, options: options)
    }

    /// The error intentionally exposes no raw input or schema detail to an HTTP client.
    /// - Parameter value: Exact instance that must receive a completed valid verdict.
    /// - Throws: `JSONHummingbirdSchemaError.invalid` for completed false; native operational failures propagate.
    public func requireValid(_ value: JSON) throws {
        guard try validate(value).isValid else { throw JSONHummingbirdSchemaError.invalid }
    }
}

/// A request value that completed schema evaluation with a false verdict.
///
/// Hummingbird answers it with `422 Unprocessable Content`. The reason does not
/// reveal the schema or the value.
public enum JSONHummingbirdSchemaError: HTTPResponseError, Sendable, Equatable {
    /// The evaluator completed and returned false, distinct from a thrown operational failure.
    case invalid

    public var status: HTTPResponse.Status { .unprocessableContent }
    public var reason: String { "JSON request body does not match the schema." }
    public var identifier: String { "json.schema.invalid" }

    public func response(from request: Request, context: some RequestContext) throws -> Response {
        try HTTPError(status, message: reason).response(from: request, context: context)
    }
}
