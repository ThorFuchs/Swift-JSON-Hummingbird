// SPDX-License-Identifier: Apache-2.0
import Foundation
import Hummingbird
import JSON
import JSONSchema

/// A JSON Schema (Draft 2020-12), compiled once and used to check request bodies.
///
/// Compile the schema at application startup, then check each request's exact
/// value. A body that does not match is answered with `422 Unprocessable Content`:
///
/// ```swift
/// let schema = try JSONHummingbirdSchema(source: #"{"type":"object","required":["id"]}"#)
///
/// router.post("items") { request, context -> JSONHummingbirdResponse in
///     let value = try await request.parseExactJSON(context: context)
///     try schema.requireValid(value)
///     return JSONHummingbirdResponse(value)
/// }
/// ```
///
/// Schemas are resolved offline. A `$ref` to a remote URL is never fetched;
/// compiling such a schema fails instead.
///
/// A compiled schema is immutable and can be shared between requests and tasks.
/// Each validation has its own finite limits.
public struct JSONHummingbirdSchema: Sendable {
    /// The compiled schema.
    public let plan: CompiledJSONSchema
    /// Limits and options for compiling the schema and validating values.
    public let options: JSONSchemaOptions

    /// Compiles a schema document.
    ///
    /// Use this initializer when you need your own limits for reading the schema
    /// document itself; prepare the `JSONSchemaDocument` with them first.
    /// - Parameters:
    ///   - document: The schema document to compile.
    ///   - options: Limits and options for compiling and validating.
    /// - Throws: `JSONSchemaCompilationFailure` for an invalid or unsupported schema
    ///   (including references that cannot be resolved offline), `JSONFailure` when
    ///   a limit is exceeded, or `JSONFailure.cancelled`.
    public init(document: JSONSchemaDocument, options: JSONSchemaOptions = .init()) throws {
        self.plan = try JSONSchemaCompiler(options: options).compile(document)
        self.options = options
    }

    /// Parses and compiles a schema from JSON text.
    ///
    /// The text is read with Swift-JSON's default limits. `options` applies to
    /// compiling and validating only; for other limits on reading the schema,
    /// use ``init(document:options:)``.
    /// - Parameters:
    ///   - source: The schema as JSON text.
    ///   - options: Limits and options for compiling and validating.
    /// - Throws: `JSONFailure` for invalid JSON or an exceeded limit,
    ///   `JSONSchemaCompilationFailure` for an invalid or unsupported schema, or `JSONFailure.cancelled`.
    public init(source: String, options: JSONSchemaOptions = .init()) throws {
        let raw = try JSONParser().parse(source)
        try self.init(document: JSONSchemaDocument(raw), options: options)
    }

    /// Validates a value and returns the result.
    ///
    /// A value that does not match is a normal result with `isValid == false`,
    /// not an error.
    /// - Parameter value: The value to check.
    /// - Returns: The validation result.
    /// - Throws: `JSONSchemaEvaluationFailure` when the schema cannot be evaluated
    ///   (for example an endless `$ref` loop), `JSONFailure` when a limit is exceeded,
    ///   or `JSONFailure.cancelled`. These are server-side problems, not a mismatch.
    public func validate(_ value: JSON) throws -> JSONValidationResult {
        try plan.validate(value, options: options)
    }

    /// Validates a value and throws ``JSONHummingbirdSchemaError/invalid`` when it does not match.
    ///
    /// Hummingbird answers that error with `422 Unprocessable Content`. The answer
    /// reveals neither the schema nor the value.
    /// - Parameter value: The value to check.
    /// - Throws: ``JSONHummingbirdSchemaError/invalid`` when the value does not match,
    ///   or the errors of ``validate(_:)`` when validation itself fails.
    public func requireValid(_ value: JSON) throws {
        guard try validate(value).isValid else { throw JSONHummingbirdSchemaError.invalid }
    }
}

/// A request body that does not match its JSON Schema.
///
/// Hummingbird answers it with `422 Unprocessable Content` and
/// `{"error":{"message":"JSON request body does not match the schema."}}`.
/// The message reveals neither the schema nor the value.
public enum JSONHummingbirdSchemaError: HTTPResponseError, Sendable, Equatable {
    /// Validation finished, and the value does not match the schema.
    case invalid

    /// Always `422 Unprocessable Content`.
    public var status: HTTPResponse.Status { .unprocessableContent }
    /// A message that is safe to show to the client.
    public var reason: String { "JSON request body does not match the schema." }
    /// A stable identifier for logs and metrics: `json.schema.invalid`.
    public var identifier: String { "json.schema.invalid" }

    /// Builds the error response: `422` with `{"error":{"message":…}}` holding ``reason``.
    /// - Parameters:
    ///   - request: The request being answered.
    ///   - context: The request context whose response encoder writes the body.
    /// - Returns: The error response.
    /// - Throws: Errors from the context's response encoder.
    public func response(from request: Request, context: some RequestContext) throws -> Response {
        try HTTPError(status, message: reason).response(from: request, context: context)
    }
}
