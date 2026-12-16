// SPDX-License-Identifier: Apache-2.0
import JSON
import JSONHummingbird
import JSONSchema
import Testing

@Suite("Offline JSON Schema admission")
struct JSONHummingbirdSchemaTests {
    private let source = #"{"type":"object","properties":{"count":{"type":"integer","minimum":0}},"required":["count"],"additionalProperties":false}"#

    @Test func validatesExactDocument() throws {
        let schema = try JSONHummingbirdSchema(source: source)
        let value = try JSONParser().parse(#"{"count":9007199254740993}"#)
        #expect(try schema.validate(value).isValid)
        try schema.requireValid(value)
    }

    @Test func invalidDoesNotMasqueradeAsOperationalFailure() throws {
        let schema = try JSONHummingbirdSchema(source: source)
        let bad = try JSONParser().parse(#"{"count":-1}"#)
        #expect(try !schema.validate(bad).isValid)
        #expect(throws: JSONHummingbirdSchemaError.invalid) { try schema.requireValid(bad) }
    }

    @Test func remoteReferencesAreNeverFetched() throws {
        do {
            _ = try JSONHummingbirdSchema(source: #"{"$ref":"https://example.invalid/never-fetch"}"#)
            Issue.record("Missing offline resource was accepted")
        } catch let failure as JSONSchemaCompilationFailure {
            #expect(failure.category == .missingResource)
        }
    }
}
