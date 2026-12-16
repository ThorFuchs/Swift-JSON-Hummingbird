// SPDX-License-Identifier: Apache-2.0
import Foundation
import Hummingbird
import HummingbirdTesting
import JSON
import JSONHummingbird
import Testing

// Keeps the examples in README.md and the DocC catalog compiling and true.

private struct Product: ResponseCodable, Equatable {
    let name: String
    let price: Double
}

/// The custom context from "Choosing a request context".
private struct AppContext: RequestContext {
    static let codec: JSONHummingbirdCodec = {
        var limits = JSONLimits.balanced
        limits[.inputBytes] = 256 * 1024
        return JSONHummingbirdCodec(parsing: .init(limits: limits))
    }()

    var coreContext: CoreRequestContextStorage
    init(source: ApplicationRequestContextSource) { coreContext = .init(source: source) }
    var requestDecoder: JSONHummingbirdCoder { .init(codec: Self.codec) }
    var responseEncoder: JSONHummingbirdCoder { .init(codec: Self.codec) }
}

private func post(_ client: some TestClientProtocol, _ path: String, _ body: String) async throws -> TestResponse {
    try await client.execute(uri: path, method: .post, headers: [.contentType: "application/json"], body: ByteBuffer(string: body))
}

@Suite("Documentation examples")
struct DocumentationExampleTests {
    @Test func customContextDecodesModels() async throws {
        let router = Router(context: AppContext.self)
        router.post("products") { request, context -> Product in
            try await request.decode(as: Product.self, context: context)
        }
        try await Application(router: router).test(.router) { client throws in
            let response = try await post(client, "/products", #"{"name":"Book","price":12.5}"#)
            #expect(response.status == .ok)
        }
    }

    @Test func exactOrderTotalKeepsItsDigits() async throws {
        let router = Router(context: BasicRequestContext.self)
        router.post("orders") { request, context -> JSONHummingbirdResponse in
            let order = try await request.parseExactJSON(context: context)
            guard let total = order.objectValue?["total"]?.numberValue else {
                throw HTTPError(.badRequest, message: "Missing total.")
            }
            #expect(try total.numericText(style: .preserved) == "19.99")
            #expect(try total.numericText() == "1999e-2")
            return JSONHummingbirdResponse(order)
        }
        try await Application(router: router).test(.router) { client throws in
            #expect(try await post(client, "/orders", #"{"total":19.99}"#).status == .ok)
            #expect(try await post(client, "/orders", #"{}"#).status == .badRequest)
        }
    }

    @Test func validateThenDecodeModel() async throws {
        let schema = try JSONHummingbirdSchema(source: #"{"type":"object","required":["name","price"]}"#)
        let router = Router(context: BasicRequestContext.self)
        router.post("products") { request, context -> JSONHummingbirdResponse in
            let value = try await request.parseExactJSON(context: context)
            try schema.requireValid(value)
            let product = try JSONValueDecoder().decode(Product.self, from: value)
            #expect(product == Product(name: "Book", price: 12.5))
            return JSONHummingbirdResponse(value)
        }
        try await Application(router: router).test(.router) { client throws in
            #expect(try await post(client, "/products", #"{"name":"Book","price":12.5}"#).status == .ok)
            #expect(try await post(client, "/products", #"{"name":"Book"}"#).status == .unprocessableContent)
        }
    }

    @Test func otherDateStrategy() throws {
        struct Event: Codable, Equatable { let at: Date }
        let codec = JSONHummingbirdCodec(coding: .init(dateStrategy: .secondsSince1970))
        let bytes = try codec.encode(Event(at: Date(timeIntervalSince1970: 60)))
        #expect(try codec.parse(bytes) == JSONParser().parse(#"{"at":60}"#))
        #expect(try codec.decode(Event.self, from: bytes) == Event(at: Date(timeIntervalSince1970: 60)))
    }

    @Test func identifierNamesCategoryAndCode() async throws {
        let router = Router(context: BasicRequestContext.self)
        router.post("exact") { request, context -> String in
            do {
                _ = try await request.parseExactJSON(context: context)
                return "ok"
            } catch let error as JSONHummingbirdRequestError {
                return error.identifier
            }
        }
        try await Application(router: router).test(.router) { client throws in
            let response = try await post(client, "/exact", #"{"a":1,"a":2}"#)
            #expect(String(buffer: response.body) == "json.syntax.duplicateKey")
        }
    }
}
