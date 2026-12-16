// SPDX-License-Identifier: Apache-2.0
import Foundation
import Hummingbird
import JSONHummingbird

let port = Int(ProcessInfo.processInfo.environment["JSONHUMMINGBIRD_PORT"] ?? "8080") ?? 8080

let schemaSource = try String(contentsOfFile: "Content/product.schema.json", encoding: .utf8)
let schema = try JSONHummingbirdSchema(source: schemaSource)

let app = Application(
    router: buildRouter(schema: schema),
    configuration: .init(address: .hostname("127.0.0.1", port: port))
)
try await app.runService()
