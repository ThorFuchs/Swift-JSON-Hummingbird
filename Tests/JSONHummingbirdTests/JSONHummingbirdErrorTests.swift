// SPDX-License-Identifier: Apache-2.0
import Foundation
import Hummingbird
import HummingbirdTesting
import JSON
import JSONHummingbird
import JSONSchema
import Testing

private func failure(_ limits: JSONLimits, _ text: String) throws -> JSONFailure {
    do {
        _ = try JSONHummingbirdCodec(parsing: .init(limits: limits)).parse(Data(text.utf8))
    } catch let failure as JSONFailure {
        return failure
    }
    Issue.record("Expected a JSONFailure")
    throw CancellationError()
}

private func post(_ client: some TestClientProtocol, _ path: String, _ body: String) async throws -> TestResponse {
    try await client.execute(uri: path, method: .post, headers: [.contentType: "application/json"], body: ByteBuffer(string: body))
}

@Suite("Status, message and identifier of every error kind")
struct JSONHummingbirdErrorTests {
    @Test func syntaxIsBadRequest() throws {
        let error = JSONHummingbirdRequestError(try failure(.balanced, #"{"a":1,"a":2}"#))
        #expect(error.status == .badRequest)
        #expect(error.reason == "Invalid JSON request body (duplicateKey).")
        #expect(error.identifier == "json.syntax.duplicateKey")
    }

    @Test func inputBytesLimitIsContentTooLarge() throws {
        var limits = JSONLimits.balanced
        limits[.inputBytes] = 4
        let error = JSONHummingbirdRequestError(try failure(limits, "[1,2,3]"))
        #expect(error.status == .contentTooLarge)
        #expect(error.reason == "JSON request body exceeds a limit (inputBytes).")
    }

    @Test func otherLimitIsBadRequestAndNamesTheLimit() throws {
        var limits = JSONLimits.balanced
        limits[.maxDepth] = 2
        let error = JSONHummingbirdRequestError(try failure(limits, "[[[1]]]"))
        #expect(error.status == .badRequest)
        #expect(error.reason == "JSON request body exceeds a limit (maxDepth).")
        #expect(error.identifier.hasPrefix("json.resource."))
    }

    @Test func invalidConfigurationIsServerError() throws {
        var limits = JSONLimits.balanced
        limits[.cancellationQuantum] = 0
        let error = JSONHummingbirdRequestError(try failure(limits, "1"))
        #expect(error.status == .internalServerError)
        #expect(error.reason == "Invalid JSON limits configuration.")
    }

    @Test func schemaErrorHasStableShape() {
        let error = JSONHummingbirdSchemaError.invalid
        #expect(error.status == .unprocessableContent)
        #expect(error.reason == "JSON request body does not match the schema.")
        #expect(error.identifier == "json.schema.invalid")
    }

    @Test func schemaFromPreparedDocument() throws {
        let raw = try JSONParser().parse(#"{"type":"integer"}"#)
        let schema = try JSONHummingbirdSchema(document: JSONSchemaDocument(raw))
        #expect(try schema.validate(.number(JSONNumber(integerLiteral: 3))).isValid)
        #expect(throws: JSONHummingbirdSchemaError.invalid) { try schema.requireValid(.string("3")) }
    }

    @Test func unencodableModelIsServerErrorWithoutPartialBody() async throws {
        let router = Router(context: JSONHummingbirdRequestContext.self)
        router.get("nan") { _, _ -> [Double] in [1, .infinity] }
        try await Application(router: router).test(.router) { client throws in
            let response = try await client.execute(uri: "/nan", method: .get)
            #expect(response.status == .internalServerError)
            #expect(!String(buffer: response.body).contains("[1"))
        }
    }

    @Test func responseOverWritingLimitIsServerError() async throws {
        var limits = JSONLimits.balanced
        limits[.outputBytes] = 4
        let codec = JSONHummingbirdCodec(writing: .init(limits: limits))
        let router = Router(context: BasicRequestContext.self)
        router.get("big") { _, _ in JSONHummingbirdResponse(.string("too long"), codec: codec) }
        try await Application(router: router).test(.router) { client throws in
            #expect(try await client.execute(uri: "/big", method: .get).status == .internalServerError)
        }
    }

    @Test func cancelledTaskDoesNotParse() async throws {
        let codec = JSONHummingbirdCodec()
        await Task {
            withUnsafeCurrentTask { $0?.cancel() }
            // Swift-JSON 2.0 reports cancellation as JSONFailure.cancelled.
            let failure = #expect(throws: JSONFailure.self) { _ = try codec.parse(Data("42".utf8)) }
            #expect(failure?.isCancellation == true)
        }.value
    }

    @Test func responsesCarryContentLength() async throws {
        let router = Router(context: JSONHummingbirdRequestContext.self)
        router.post("exact") { request, context -> JSONHummingbirdResponse in
            JSONHummingbirdResponse(try await request.parseExactJSON(context: context))
        }
        try await Application(router: router).test(.live) { client throws in
            let response = try await post(client, "/exact", #"{"id":1}"#)
            #expect(response.headers[.contentLength] == "8")
            #expect(String(buffer: response.body) == #"{"id":1}"#)
        }
    }

    @Test func concurrentRequestsShareOneCoder() async throws {
        let router = Router(context: JSONHummingbirdRequestContext.self)
        router.post("exact") { request, context -> JSONHummingbirdResponse in
            JSONHummingbirdResponse(try await request.parseExactJSON(context: context))
        }
        try await Application(router: router).test(.router) { client throws in
            try await withThrowingTaskGroup(of: Bool.self) { group in
                for index in 0..<32 {
                    group.addTask {
                        let body = #"{"n":900719925474099\#(index)}"#
                        let response = try await post(client, "/exact", body)
                        // Compare values: the normalized spelling may differ from the request text.
                        return try JSONParser().parse(String(buffer: response.body)) == JSONParser().parse(body)
                    }
                }
                for try await matched in group { #expect(matched) }
            }
        }
    }
}
