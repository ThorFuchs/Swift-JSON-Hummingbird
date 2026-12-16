// SPDX-License-Identifier: Apache-2.0
import Foundation
import JSON
import JSONHummingbird
import Testing

func expectFailure(_ category: JSONFailure.Category, code: JSONFailure.Code? = nil, _ work: () throws -> Void) throws {
    do { try work(); Issue.record("Expected a structured JSON failure") }
    catch let error as JSONFailure {
        #expect(error.category == category)
        if let code { #expect(error.code == code) }
    }
}

private struct ContextProbe: Codable, Sendable {
    static let key = CodingUserInfoKey(rawValue: "jsonhummingbird.context")!
    let value: String
    init(_ value: String = "unused") { self.value = value }
    init(from decoder: any Decoder) throws {
        value = decoder.userInfo[Self.key] as? String ?? "missing"
    }
    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(encoder.userInfo[Self.key] as? String ?? "missing")
    }
}

@Suite("Exact JSON and native model paths")
struct JSONHummingbirdCodecTests {
    private struct User: Codable, Equatable, Sendable {
        let name: String
        let visits: Int
    }

    @Test("exact numbers round-trip", arguments: ["9007199254740993", "0.1", "1e400", "18446744073709551616"])
    func exactNumbers(_ source: String) throws {
        let codec = JSONHummingbirdCodec()
        let value = try codec.parse(Data(source.utf8))
        #expect(try codec.parse(codec.serialize(value)) == value)
    }

    @Test func largeIntegerKeepsItsDigits() throws {
        let value = try JSONHummingbirdCodec().parse(Data(#"{"n":9007199254740993}"#.utf8))
        #expect(try value.objectValue?["n"]?.numberValue?.numericText() == "9007199254740993")
    }

    @Test func composedAndDecomposedKeysRemainDistinct() throws {
        let object = try #require(JSONHummingbirdCodec().parse(Data("{\"é\":1,\"e\u{301}\":2}".utf8)).objectValue)
        #expect(object.members.count == 2)
    }

    @Test func duplicateKeysAreSyntaxFailures() throws {
        try expectFailure(.syntax, code: .duplicateKey) {
            _ = try JSONHummingbirdCodec().parse(Data(#"{"a":1,"a":2}"#.utf8))
        }
    }

    @Test func typedModelRoundTrip() throws {
        let codec = JSONHummingbirdCodec()
        let user = User(name: "Ada", visits: 17)
        #expect(try codec.decode(User.self, from: codec.encode(user)) == user)
    }

    @Test("Codable integer, binary float and key domains")
    func modelDomain() throws {
        let codec = JSONHummingbirdCodec()
        #expect(try codec.decode(UInt64.self, from: Data("18446744073709551615".utf8)) == UInt64.max)
        #expect(throws: DecodingError.self) { _ = try codec.decode(UInt64.self, from: Data("18446744073709551616".utf8)) }
        #expect(try codec.decode(Double.self, from: Data("0.1".utf8)) == 0.1)
        #expect(throws: DecodingError.self) { _ = try codec.decode(Double.self, from: Data("1e400".utf8)) }
        #expect(throws: DecodingError.self) { _ = try codec.decode([String: Int].self, from: Data("{\"é\":1,\"e\u{301}\":2}".utf8)) }
    }

    @Test("userInfo defaults and per-call override")
    func userInfo() throws {
        let codec = JSONHummingbirdCodec(coding: .init(userInfo: [ContextProbe.key: "default"]))
        #expect(try codec.decode(ContextProbe.self, from: Data("null".utf8)).value == "default")
        let info = [ContextProbe.key: "call"]
        #expect(try codec.decode(ContextProbe.self, from: Data("null".utf8), userInfo: info).value == "call")
        #expect(try codec.parse(codec.encode(ContextProbe(), userInfo: info)).stringValue == "call")
    }

    @Test func separateStageLimits() throws {
        var limits = JSONLimits.balanced
        limits[.inputBytes] = 1
        try expectFailure(.resource) { _ = try JSONHummingbirdCodec(parsing: .init(limits: limits)).parse(Data("{}".utf8)) }
        limits = .balanced
        limits[.outputBytes] = 1
        try expectFailure(.resource) { _ = try JSONHummingbirdCodec(writing: .init(limits: limits)).serialize(.boolean(true)) }
    }
}
