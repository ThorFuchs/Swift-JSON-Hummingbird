// SPDX-License-Identifier: Apache-2.0
import Hummingbird
import JSON
import JSONHummingbird

/// A typed model. With `JSONHummingbirdRequestContext` it is decoded and encoded by Swift-JSON.
struct Product: ResponseCodable {
    let name: String
    let price: Double
    let tags: [String]?
}

func buildRouter(schema: JSONHummingbirdSchema) -> Router<JSONHummingbirdRequestContext> {
    let router = Router(context: JSONHummingbirdRequestContext.self)

    router.get("health") { _, _ in "ok" }

    // Exact values: no Codable, no Double. Large integers and long decimals survive.
    router.post("echo") { request, context -> JSONHummingbirdResponse in
        JSONHummingbirdResponse(try await request.parseExactJSON(context: context))
    }

    // Typed content through Hummingbird's normal `request.decode(as:context:)` API.
    router.post("products") { request, context -> Product in
        try await request.decode(as: Product.self, context: context)
    }

    // Exact value checked against an offline JSON Schema, compiled once at startup.
    router.post("products/validated") { request, context -> JSONHummingbirdResponse in
        let value = try await request.parseExactJSON(context: context)
        try schema.requireValid(value)
        return JSONHummingbirdResponse(value)
    }
    return router
}
