// SPDX-License-Identifier: Apache-2.0
import Foundation
import Hummingbird
import HummingbirdTesting
import JSON
import JSONHummingbird
import Testing

private struct Item: ResponseCodable, Equatable {
    let id: Int
}

/// A context whose parser admits at most 8 bytes, to reach the parser's `inputBytes` limit.
private struct SmallParserContext: RequestContext {
    static let codec: JSONHummingbirdCodec = {
        var limits = JSONLimits.balanced
        limits[.inputBytes] = 8
        return JSONHummingbirdCodec(parsing: .init(limits: limits))
    }()
    var coreContext: CoreRequestContextStorage
    init(source: ApplicationRequestContextSource) { coreContext = .init(source: source) }
    var requestDecoder: JSONHummingbirdCoder { .init(codec: Self.codec) }
    var responseEncoder: JSONHummingbirdCoder { .init(codec: Self.codec) }
}

/// A context whose Hummingbird upload limit is 8 bytes.
private struct SmallUploadContext: RequestContext {
    var coreContext: CoreRequestContextStorage
    init(source: ApplicationRequestContextSource) { coreContext = .init(source: source) }
    var maxUploadSize: Int { 8 }
    var requestDecoder: JSONHummingbirdCoder { .init() }
    var responseEncoder: JSONHummingbirdCoder { .init() }
}

private let schema = try! JSONHummingbirdSchema(source: #"{"type":"object","required":["id"]}"#)

private func makeApp<Context: RequestContext>(
    _ context: Context.Type,
    codec: JSONHummingbirdCodec = .init()
) -> some ApplicationProtocol where Context.Decoder == JSONHummingbirdCoder, Context.Source == ApplicationRequestContextSource {
    let router = Router(context: Context.self)
    router.post("typed") { request, context -> Item in
        try await request.decode(as: Item.self, context: context)
    }
    router.post("exact") { request, context -> JSONHummingbirdResponse in
        JSONHummingbirdResponse(try await request.parseExactJSON(context: context, using: codec), codec: codec)
    }
    router.post("validated") { request, context -> JSONHummingbirdResponse in
        let value = try await request.parseExactJSON(context: context, using: codec)
        try schema.requireValid(value)
        return JSONHummingbirdResponse(value, codec: codec)
    }
    return Application(router: router)
}

private func post(
    _ client: some TestClientProtocol, _ path: String, _ body: String
) async throws -> TestResponse {
    try await client.execute(
        uri: path, method: .post, headers: [.contentType: "application/json"], body: ByteBuffer(string: body)
    )
}

@Suite("HTTP behavior through Hummingbird's router")
struct JSONHummingbirdHTTPTests {
    @Test func exactRouteKeepsNumbersAndSetsContentType() async throws {
        try await makeApp(JSONHummingbirdRequestContext.self).test(.router) { client throws in
            let response = try await post(client, "/exact", #"{"id":9007199254740993,"price":0.10}"#)
            #expect(response.status == .ok)
            #expect(response.headers[.contentType] == "application/json; charset=utf-8")
            let value = try JSONParser().parse(Data(buffer: response.body))
            #expect(try value.objectValue?["id"]?.numberValue?.numericText() == "9007199254740993")
        }
    }

    @Test func typedRouteDecodesAndEncodesWithSwiftJSON() async throws {
        try await makeApp(JSONHummingbirdRequestContext.self).test(.router) { client throws in
            let response = try await post(client, "/typed", #"{"id":42}"#)
            #expect(response.status == .ok)
            #expect(response.headers[.contentType] == "application/json; charset=utf-8")
            #expect(String(buffer: response.body) == #"{"id":42}"#)
        }
    }

    @Test(arguments: ["/typed", "/exact", "/validated"])
    func malformedBodyIsBadRequest(path: String) async throws {
        try await makeApp(JSONHummingbirdRequestContext.self).test(.router) { client throws in
            #expect(try await post(client, path, #"{"id":1,}"#).status == .badRequest)
            #expect(try await post(client, path, #"{"id":1,"id":2}"#).status == .badRequest)
        }
    }

    @Test func errorBodyNamesTheCodeButNotTheRequest() async throws {
        try await makeApp(JSONHummingbirdRequestContext.self).test(.router) { client throws in
            let response = try await post(client, "/exact", #"{"secret-token":1,"secret-token":2}"#)
            #expect(response.status == .badRequest)
            let body = String(buffer: response.body)
            #expect(body == #"{"error":{"message":"Invalid JSON request body (duplicateKey)."}}"#)
            #expect(!body.contains("secret-token"))
        }
    }

    @Test(arguments: ["/typed", "/exact"])
    func bodyOverParserLimitIsContentTooLarge(path: String) async throws {
        try await makeApp(SmallParserContext.self, codec: SmallParserContext.codec).test(.router) { client throws in
            #expect(try await post(client, path, #"{"id":123456789}"#).status == .contentTooLarge)
        }
    }

    @Test(arguments: ["/typed", "/exact"])
    func bodyOverUploadLimitIsContentTooLarge(path: String) async throws {
        try await makeApp(SmallUploadContext.self).test(.router) { client throws in
            #expect(try await post(client, path, #"{"id":123456789}"#).status == .contentTooLarge)
        }
    }

    @Test func modelMismatchIsBadRequest() async throws {
        try await makeApp(JSONHummingbirdRequestContext.self).test(.router) { client throws in
            #expect(try await post(client, "/typed", #"{"id":"one"}"#).status == .badRequest)
            #expect(try await post(client, "/typed", #"{"id":1e400}"#).status == .badRequest)
        }
    }

    @Test func schemaRejectionIsUnprocessableContent() async throws {
        try await makeApp(JSONHummingbirdRequestContext.self).test(.router) { client throws in
            let rejected = try await post(client, "/validated", #"{"name":"x"}"#)
            #expect(rejected.status == .unprocessableContent)
            #expect(!String(buffer: rejected.body).contains("name"))
            #expect(try await post(client, "/validated", #"{"id":1}"#).status == .ok)
        }
    }

    @Test func liveServerAnswersTheSameWay() async throws {
        try await makeApp(JSONHummingbirdRequestContext.self).test(.live) { client throws in
            #expect(try await post(client, "/exact", #"{"id":1}"#).status == .ok)
            #expect(try await post(client, "/exact", #"{"id":1,}"#).status == .badRequest)
        }
    }
}
