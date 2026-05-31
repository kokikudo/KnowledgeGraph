//
//  KnowledgeGraphApp.swift
//  KnowledgeGraph
//
//  Created by kudo koki on 2026/05/31.
//

import SwiftUI
import SwiftSyntax
import SwiftParser

@main
struct KnowledgeGraphApp: App {
    
    init() {
        test()
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
    
    func test() {
        let source = """
        class Example {
            public private(set) var hoge = "Hello, World!"

            public init() {
            }
        }
        """

        let sourceFile: SourceFileSyntax = try! Parser.parse(source: source)
        dump(sourceFile)
    }
}
