import SwiftSyntax
import SwiftParser

final class GraphTagExtractor: SyntaxVisitor {
    var exports: [ParsedExport] = []
    let filePath: String
    let locationConverter: SourceLocationConverter
    var parentTypeName: String?

    init(filePath: String, locationConverter: SourceLocationConverter) {
        self.filePath = filePath
        self.locationConverter = locationConverter
        super.init(viewMode: .sourceAccurate)
    }

    // MARK: - Type declarations (set parentTypeName so methods are named "Type.method")

    override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
        parentTypeName = node.name.text
        extractIfTagged(name: node.name.text, trivia: node.leadingTrivia,
                        position: node.positionAfterSkippingLeadingTrivia,
                        endPosition: node.endPosition, modifiers: node.modifiers)
        return .visitChildren
    }

    override func visitPost(_ node: ClassDeclSyntax) { parentTypeName = nil }

    override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
        parentTypeName = node.name.text
        extractIfTagged(name: node.name.text, trivia: node.leadingTrivia,
                        position: node.positionAfterSkippingLeadingTrivia,
                        endPosition: node.endPosition, modifiers: node.modifiers)
        return .visitChildren
    }

    override func visitPost(_ node: StructDeclSyntax) { parentTypeName = nil }

    override func visit(_ node: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind {
        extractIfTagged(name: node.name.text, trivia: node.leadingTrivia,
                        position: node.positionAfterSkippingLeadingTrivia,
                        endPosition: node.endPosition, modifiers: node.modifiers)
        return .visitChildren
    }

    override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
        extractIfTagged(name: node.name.text, trivia: node.leadingTrivia,
                        position: node.positionAfterSkippingLeadingTrivia,
                        endPosition: node.endPosition, modifiers: node.modifiers)
        return .visitChildren
    }

    override func visit(_ node: TypeAliasDeclSyntax) -> SyntaxVisitorContinueKind {
        extractIfTagged(name: node.name.text, trivia: node.leadingTrivia,
                        position: node.positionAfterSkippingLeadingTrivia,
                        endPosition: node.endPosition, modifiers: node.modifiers)
        return .skipChildren
    }

    // MARK: - Variable declarations

    override func visit(_ node: VariableDeclSyntax) -> SyntaxVisitorContinueKind {
        let allDocLines = extractAllDocLines(from: node.leadingTrivia)
        let graphLines = allDocLines.filter { $0.contains("graph-") }
        guard let tags = parseGraphTags(from: graphLines) else { return .skipChildren }

        for binding in node.bindings {
            guard let ident = binding.pattern.as(IdentifierPatternSyntax.self) else { continue }
            let baseName = ident.identifier.text
            let fullName = parentTypeName.map { "\($0).\(baseName)" } ?? baseName
            exports.append(ParsedExport(
                name: fullName,
                filePath: filePath,
                startLine: locationConverter.location(for: node.positionAfterSkippingLeadingTrivia).line,
                endLine: locationConverter.location(for: node.endPosition).line,
                isExported: hasPublicOrOpenModifier(node.modifiers),
                tags: tags,
                jsdocText: allDocLines.isEmpty ? nil : allDocLines.joined(separator: "\n")
            ))
        }
        return .skipChildren
    }

    // MARK: - Function declarations

    override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
        let allDocLines = extractAllDocLines(from: node.leadingTrivia)
        let graphLines = allDocLines.filter { $0.contains("graph-") }
        guard let tags = parseGraphTags(from: graphLines) else { return .visitChildren }

        let baseName = node.name.text
        let fullName = parentTypeName.map { "\($0).\(baseName)" } ?? baseName

        exports.append(ParsedExport(
            name: fullName,
            filePath: filePath,
            startLine: locationConverter.location(for: node.positionAfterSkippingLeadingTrivia).line,
            endLine: locationConverter.location(for: node.endPosition).line,
            isExported: hasPublicOrOpenModifier(node.modifiers),
            tags: tags,
            jsdocText: allDocLines.isEmpty ? nil : allDocLines.joined(separator: "\n")
        ))
        return .visitChildren
    }

    // MARK: - Helpers

    private func extractIfTagged(
        name: String,
        trivia: Trivia,
        position: AbsolutePosition,
        endPosition: AbsolutePosition,
        modifiers: DeclModifierListSyntax
    ) {
        let allDocLines = extractAllDocLines(from: trivia)
        let graphLines = allDocLines.filter { $0.contains("graph-") }
        guard let tags = parseGraphTags(from: graphLines) else { return }
        exports.append(ParsedExport(
            name: name,
            filePath: filePath,
            startLine: locationConverter.location(for: position).line,
            endLine: locationConverter.location(for: endPosition).line,
            isExported: hasPublicOrOpenModifier(modifiers),
            tags: tags,
            jsdocText: allDocLines.isEmpty ? nil : allDocLines.joined(separator: "\n")
        ))
    }

    private func hasPublicOrOpenModifier(_ modifiers: DeclModifierListSyntax) -> Bool {
        modifiers.contains {
            $0.name.tokenKind == .keyword(.public) || $0.name.tokenKind == .keyword(.open)
        }
    }

    private func extractAllDocLines(from trivia: Trivia) -> [String] {
        trivia.pieces.compactMap {
            guard case let .docLineComment(doc) = $0 else { return nil }
            return doc
        }
    }

    private func parseGraphTags(from docs: [String]) -> ParsedGraphTags? {
        guard !docs.isEmpty else { return nil }
        let annotations = parseGraphAnnotations(from: docs)

        var stack: String?
        var domains: [String] = []
        var business: String?
        var connects: [GraphConnection] = []
        var nodeType: String?

        for annotation in annotations {
            switch annotation {
            case .stack(let s):      stack = s
            case .nodeType(let s):   nodeType = s
            case .domain(let arr):   domains = arr
            case .business(let s):   business = s
            case .connects(let arr): connects = arr
            case .unknown:           continue
            }
        }

        let tags = ParsedGraphTags(stack: stack, domains: domains, business: business, connects: connects, nodeType: nodeType)
        guard stack != nil || !domains.isEmpty || business != nil || !connects.isEmpty || nodeType != nil else {
            return nil
        }
        return tags
    }

    private func parseGraphAnnotations(from lines: [String]) -> [GraphAnnotation] {
        var stack: String?
        var business: String?
        var nodeType: String?
        var domains: [String] = []
        var connects: [GraphConnection] = []
        var unknowns: [(key: String, value: String)] = []

        for line in lines {
            guard let (key, value) = extractKeyValue(from: line) else { continue }
            switch key {
            case "graph-stack":    stack = value
            case "graph-business": business = value
            case "graph-node":     nodeType = value
            case "graph-domain":   domains.append(value)
            case "graph-connects":
                guard let conn = parseGraphConnection(from: value) else { continue }
                connects.append(conn)
            default:               unknowns.append((key: key, value: value))
            }
        }

        var result: [GraphAnnotation] = []
        if let stack    { result.append(.stack(stack)) }
        if let business { result.append(.business(business)) }
        if let nodeType { result.append(.nodeType(nodeType)) }
        if !domains.isEmpty  { result.append(.domain(domains)) }
        if !connects.isEmpty { result.append(.connects(connects)) }
        unknowns.forEach { result.append(.unknown(key: $0.key, value: $0.value)) }
        return result
    }

    private func parseGraphConnection(from line: String) -> GraphConnection? {
        // @graph-connects none は「アウトバウンドエッジなし」のセンチネル
        guard line.trimmingCharacters(in: .whitespaces).lowercased() != "none" else { return nil }

        let pattern = /^(\S+)\s+\[([^\]]+)\]\s*(.*)/
        guard let match = line.firstMatch(of: pattern) else { return nil }

        let target = String(match.1)
        let bracketContent = String(match.2)
        let description = String(match.3).trimmingCharacters(in: .whitespaces)
        let parts = bracketContent.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }

        var cardinality: String?
        var via: String?
        for part in parts.dropFirst() {
            if part.hasPrefix("via:") { via = String(part.dropFirst(4)) }
            else if !part.isEmpty     { cardinality = part }
        }

        return GraphConnection(target: target, relationship: parts.first ?? "", cardinality: cardinality, via: via, description: description)
    }

    /// `/// - graph-KEY: VALUE` 形式の行をキーと値に分解する
    private func extractKeyValue(from line: String) -> (key: String, value: String)? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard trimmed.hasPrefix("///") else { return nil }
        let content = trimmed.dropFirst(3).trimmingCharacters(in: .whitespaces)
        guard content.hasPrefix("- graph-") else { return nil }
        let body = content.dropFirst(2)
        guard let colonIndex = body.firstIndex(of: ":") else { return nil }
        let key   = String(body[body.startIndex..<colonIndex])
        let value = String(body[body.index(after: colonIndex)...]).trimmingCharacters(in: .whitespaces)
        return (key, value)
    }
}

func extractNodes(from filePath: String) throws -> [ParsedExport] {
    let source = try String(contentsOfFile: filePath, encoding: .utf8)
    let tree = Parser.parse(source: source)
    let converter = SourceLocationConverter(fileName: filePath, tree: tree)
    let extractor = GraphTagExtractor(filePath: filePath, locationConverter: converter)
    extractor.walk(tree)
    return extractor.exports
}
