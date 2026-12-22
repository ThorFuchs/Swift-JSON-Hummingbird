// SPDX-License-Identifier: Apache-2.0
import Hummingbird
import JSONHummingbird

struct Product: ResponseCodable {
    let name: String
    let price: Double
}

let router = Router(context: JSONHummingbirdRequestContext.self)

// Codable models, through Swift JSON
router.post("products") { request, context -> Product in
    try await request.decode(as: Product.self, context: context)
}

// Exact values, no Codable
router.post("echo") { request, context -> JSONHummingbirdResponse in
    JSONHummingbirdResponse(try await request.parseExactJSON(context: context))
}

let app = Application(router: router)
try await app.runService()
