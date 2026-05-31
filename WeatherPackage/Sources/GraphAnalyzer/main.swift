import Foundation

let args = CommandLine.arguments
guard args.count > 1 else {
    fputs("Usage: GraphAnalyzer <swift-file-or-directory>\n", stderr)
    exit(1)
}

let inputPath = args[1]
var filePaths: [String] = []

var isDir: ObjCBool = false
if FileManager.default.fileExists(atPath: inputPath, isDirectory: &isDir) {
    if isDir.boolValue {
        let enumerator = FileManager.default.enumerator(atPath: inputPath)
        while let file = enumerator?.nextObject() as? String {
            if file.hasSuffix(".swift") {
                filePaths.append((inputPath as NSString).appendingPathComponent(file))
            }
        }
    } else {
        filePaths.append(inputPath)
    }
} else {
    fputs("Error: path not found — \(inputPath)\n", stderr)
    exit(1)
}

var allExports: [ParsedExport] = []
for path in filePaths {
    do {
        allExports.append(contentsOf: try extractNodes(from: path))
    } catch {
        fputs("Error: failed to process \(path) — \(error)\n", stderr)
    }
}

let records = buildGraphRecords(from: allExports)
guard !records.isEmpty else { exit(0) }

do {
    let cwd = FileManager.default.currentDirectoryPath as NSString

    let ndjsonPath = cwd.appendingPathComponent("output.ndjson")
    try toNDJSON(records).write(toFile: ndjsonPath, atomically: true, encoding: .utf8)
    fputs("Wrote \(records.count) records to \(ndjsonPath)\n", stderr)

    let jsonPath = cwd.appendingPathComponent("output.json")
    try toJSON(records).write(toFile: jsonPath, atomically: true, encoding: .utf8)
    fputs("Wrote \(records.count) records to \(jsonPath)\n", stderr)
} catch {
    fputs("Error: \(error)\n", stderr)
    exit(1)
}
