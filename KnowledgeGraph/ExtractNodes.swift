import SwiftSyntax
import SwiftParser

struct ParsedGraphTags {
    var stack: String?
    var domain: [String]
    var business: String?
    var connects: [GraphConnection]
    var nodeKind: String?  // Function, Class, ApiEndpoint等
}

struct GraphConnection {
    var target: String        // "FavoriteEntity"
    var edgeType: String      // "reads_from"
    var via: String?          // "userId"
    var description: String?  // "ローカルキャッシュ取得"
}

struct GraphNode {
    let id: String
    let kind: String
    let tags: ParsedGraphTags
}

//final class Test: SyntaxVisitor {
//    
//}
//
//final class GraphTagExtractor: SyntaxVisitor {
//    var nodes: [GraphNode] = []
//    let filePath: String
//
//    init(filePath: String) {
//        self.filePath = filePath
//        super.init(viewMode: .sourceAccurate)
//    }
//
//    // 関数宣言を訪問
//    override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
//        if let docComment = extractDocComment(from: node.leadingTrivia),
//           let tags = parseGraphTags(from: docComment) {
//            let name = node.name.text
//            let qualifiedName = "\(filePath):\(name)"
//            nodes.append(GraphNode(
//                id: qualifiedName,
//                kind: tags.nodeKind ?? "Function",
//                tags: tags
//            ))
//        }
//        return .visitChildren
//    }
//
//    // クラス、構造体、メソッドも同じパターンで visit() を実装
//    override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind { /* ... */ }
//    override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind { /* ... */ }
//
//    private func extractDocComment(from trivia: Trivia) -> String? {
//        // Trivia から /// で始まる行だけ抽出して結合
//    }
//
//    private func parseGraphTags(from comment: String) -> ParsedGraphTags? {
//        // "- graph-business:" などを正規表現で拾う
//    }
//}
//
//// エントリポイント
//func extractNodes(from filePath: String) throws -> [GraphNode] {
//    let source = try String(contentsOfFile: filePath)
//    let tree = Parser.parse(source: source)
//    let extractor = GraphTagExtractor(filePath: filePath)
//    extractor.walk(tree)
//    return extractor.nodes
//}
