import Foundation

func buildNodeRecord(from export: ParsedExport) -> NodeRecord {
    NodeRecord(
        id: "\(export.filePath):\(export.name)",
        name: export.name,
        filePath: export.filePath,
        startLine: export.startLine,
        endLine: export.endLine,
        isExported: export.isExported,
        nodeType: export.tags.nodeType,
        stack: export.tags.stack,
        domains: export.tags.domains,
        business: export.tags.business,
        jsdocText: export.jsdocText
    )
}

func buildEdgeRecords(from export: ParsedExport) -> [EdgeRecord] {
    let sourceId = "\(export.filePath):\(export.name)"
    return export.tags.connects.map { conn in
        let viaStr = conn.via.map { "[via:\($0)]" } ?? ""
        return EdgeRecord(
            id: "\(sourceId)--\(conn.relationship)\(viaStr)-->\(conn.target)",
            sourceId: sourceId,
            targetId: conn.target,
            edgeType: conn.relationship,
            cardinality: conn.cardinality,
            via: conn.via,
            description: conn.description
        )
    }
}

func buildGraphRecords(from exports: [ParsedExport]) -> [GraphRecord] {
    exports.flatMap { export in
        [GraphRecord.node(buildNodeRecord(from: export))]
        + buildEdgeRecords(from: export).map { GraphRecord.edge($0) }
    }
}

func toNDJSON(_ records: [GraphRecord]) -> String {
    records.map(\.jsonString).joined(separator: "\n")
}

func toJSON(_ records: [GraphRecord]) -> String {
    let items = records.map { record -> String in
        let obj = record.prettyJSONString
        return "  " + obj.replacingOccurrences(of: "\n", with: "\n  ")
    }
    return "[\n\(items.joined(separator: ",\n"))\n]"
}
