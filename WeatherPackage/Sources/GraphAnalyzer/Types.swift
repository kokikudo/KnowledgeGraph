import Foundation

// MARK: - JSON helpers

private extension String {
    /// JSON文字列としてエスケープし、ダブルクォートで囲む
    var jsonEncoded: String {
        "\"" + self
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: "\\n")
            .replacingOccurrences(of: "\r", with: "\\r")
            .replacingOccurrences(of: "\t", with: "\\t")
        + "\""
    }
}

private func buildJSONObject(_ fields: [(String, String)], pretty: Bool = false) -> String {
    let sep = pretty ? ": " : ":"
    let pairs = fields.map { "\"\($0)\"\(sep)\($1)" }
    guard pretty else { return "{\(pairs.joined(separator: ","))}" }
    return "{\n" + pairs.map { "  \($0)" }.joined(separator: ",\n") + "\n}"
}

// MARK: - Extractor types

/// 各宣言のタグデータ
struct ParsedGraphTags {
    var stack: String?
    var domains: [String]
    var business: String?
    var connects: [GraphConnection]
    var nodeType: String?
}

/// 他ノードとの関係性(エッジ)
struct GraphConnection {
    let target: String
    let relationship: String
    let cardinality: String?
    let via: String?
    let description: String
}

/// ノードの出力データ
struct ParsedExport {
    let name: String
    let filePath: String
    let startLine: Int
    let endLine: Int
    let isExported: Bool
    let tags: ParsedGraphTags
    let jsdocText: String?
}

// MARK: - Output record types

/// NDJSON node record
struct NodeRecord {
    let kind = "node"
    let id: String
    let name: String
    let filePath: String
    let startLine: Int
    let endLine: Int
    let isExported: Bool
    let nodeType: String?
    let stack: String?
    let domains: [String]
    let business: String?
    let jsdocText: String?

    var jsonString: String { buildJSONObject(jsonFields) }
    var prettyJSONString: String { buildJSONObject(jsonFields, pretty: true) }

    private var jsonFields: [(String, String)] {[
        ("kind",       kind.jsonEncoded),
        ("id",         id.jsonEncoded),
        ("name",       name.jsonEncoded),
        ("filePath",   filePath.jsonEncoded),
        ("startLine",  "\(startLine)"),
        ("endLine",    "\(endLine)"),
        ("isExported", "\(isExported)"),
        ("nodeType",   nodeType?.jsonEncoded ?? "null"),
        ("stack",      stack?.jsonEncoded ?? "null"),
        ("domains",    "[\(domains.map(\.jsonEncoded).joined(separator: ","))]"),
        ("business",   business?.jsonEncoded ?? "null"),
        ("jsdocText",  jsdocText?.jsonEncoded ?? "null"),
    ]}
}

/// NDJSON edge record
struct EdgeRecord {
    let kind = "edge"
    let id: String
    let sourceId: String
    let targetId: String
    let edgeType: String
    let cardinality: String?
    let via: String?
    let description: String

    var jsonString: String { buildJSONObject(jsonFields) }
    var prettyJSONString: String { buildJSONObject(jsonFields, pretty: true) }

    private var jsonFields: [(String, String)] {[
        ("kind",        kind.jsonEncoded),
        ("id",          id.jsonEncoded),
        ("sourceId",    sourceId.jsonEncoded),
        ("targetId",    targetId.jsonEncoded),
        ("edgeType",    edgeType.jsonEncoded),
        ("cardinality", cardinality?.jsonEncoded ?? "null"),
        ("via",         via?.jsonEncoded ?? "null"),
        ("description", description.jsonEncoded),
    ]}
}

/// NDJSON 出力レコード型（node と edge を統一的に扱う）
enum GraphRecord {
    case node(NodeRecord)
    case edge(EdgeRecord)

    var jsonString: String {
        switch self {
        case .node(let r): return r.jsonString
        case .edge(let r): return r.jsonString
        }
    }

    var prettyJSONString: String {
        switch self {
        case .node(let r): return r.prettyJSONString
        case .edge(let r): return r.prettyJSONString
        }
    }
}

/// - graph-~ で表現する宣言形式
enum GraphAnnotation {
    case stack(String)
    case nodeType(String)
    case domain([String])
    case business(String)
    case connects([GraphConnection])
    case unknown(key: String, value: String)
}
