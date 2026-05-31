/// 各宣言のタグデータ
struct ParsedGraphTags {
    var stack: String?
    var domains: [String]
    var business: String?
    var connects: [GraphConnection]
    var nodeType: String?  // Function, Class, ApiEndpoint等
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

/// NDJSON node record
struct NodeRecord: Encodable {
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

    enum CodingKeys: String, CodingKey {
        case kind, id, name, filePath, startLine, endLine, isExported
        case nodeType, stack, domains, business, jsdocText
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(kind,       forKey: .kind)
        try c.encode(id,         forKey: .id)
        try c.encode(name,       forKey: .name)
        try c.encode(filePath,   forKey: .filePath)
        try c.encode(startLine,  forKey: .startLine)
        try c.encode(endLine,    forKey: .endLine)
        try c.encode(isExported, forKey: .isExported)
        try c.encode(nodeType,   forKey: .nodeType)   // nil → null
        try c.encode(stack,      forKey: .stack)
        try c.encode(domains,    forKey: .domains)
        try c.encode(business,   forKey: .business)
        try c.encode(jsdocText,  forKey: .jsdocText)
    }
}

/// NDJSON edge record
struct EdgeRecord: Encodable {
    let kind = "edge"
    let id: String
    let sourceId: String
    let targetId: String
    let edgeType: String
    let cardinality: String?
    let via: String?
    let description: String

    enum CodingKeys: String, CodingKey {
        case kind, id, sourceId, targetId, edgeType, cardinality, via, description
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(kind,        forKey: .kind)
        try c.encode(id,          forKey: .id)
        try c.encode(sourceId,    forKey: .sourceId)
        try c.encode(targetId,    forKey: .targetId)
        try c.encode(edgeType,    forKey: .edgeType)
        try c.encode(cardinality, forKey: .cardinality)  // nil → null
        try c.encode(via,         forKey: .via)
        try c.encode(description, forKey: .description)
    }
}

/// NDJSON 出力レコード型（node と edge を統一的に扱う）
enum GraphRecord: Encodable {
    case node(NodeRecord)
    case edge(EdgeRecord)

    func encode(to encoder: Encoder) throws {
        switch self {
        case .node(let r): try r.encode(to: encoder)
        case .edge(let r): try r.encode(to: encoder)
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
