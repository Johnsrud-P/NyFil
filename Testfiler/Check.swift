import AppKit

@main
struct Check {
    static func main() throws {
        let resources = Bundle(path: CommandLine.arguments[1])!
        let dir = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: false)

        for format in FileKind.allCases {
            let first = try format.create(in: dir, resources: resources)
            let original = try Data(contentsOf: first)
            let second = try format.create(in: dir, resources: resources)
            precondition(second.lastPathComponent == "\(format.filename) 2.\(format.fileExtension)")
            precondition(first.pathExtension == format.fileExtension)
            let current = try Data(contentsOf: first)
            let copy = try Data(contentsOf: second)
            precondition(original == current && original == copy)
        }

        DispatchQueue.concurrentPerform(iterations: 20) { _ in
            do {
                _ = try FileKind.text.create(in: dir, resources: resources)
            } catch {
                fatalError(error.localizedDescription)
            }
        }
        let txt = try FileManager.default.contentsOfDirectory(atPath: dir.path).filter { $0.hasSuffix(".txt") }
        precondition(txt.count == 22)

        // Innholdet i de nye filtypene.
        let json = try Data(contentsOf: dir.appendingPathComponent("Ny JSON-fil.json"))
        let parsed = try JSONSerialization.jsonObject(with: json)
        precondition(parsed is [String: Any])
        let html = String(decoding: try Data(contentsOf: dir.appendingPathComponent("Ny HTML-fil.html")), as: UTF8.self)
        precondition(html.hasPrefix("<!doctype html>") && html.contains("charset=\"utf-8\""))
        let rtfURL = dir.appendingPathComponent("Nytt RTF-dokument.rtf")
        _ = try NSAttributedString(url: rtfURL, options: [.documentType: NSAttributedString.DocumentType.rtf], documentAttributes: nil)
        let markdown = try Data(contentsOf: dir.appendingPathComponent("Ny Markdown-fil.md"))
        precondition(markdown.isEmpty)

        // Innstillinger: standardvalg, av/på og eldre filer uten alle felt.
        var settings = NyfilSettings()
        precondition(settings.enabledKinds == [.excel, .word, .powerPoint, .text])
        settings.set(.markdown, enabled: true)
        settings.set(.powerPoint, enabled: false)
        settings.showMove = false
        let decoded = try JSONDecoder().decode(NyfilSettings.self, from: try JSONEncoder().encode(settings))
        precondition(decoded == settings && decoded.enabledKinds == [.excel, .word, .text, .markdown])
        let partial = try JSONDecoder().decode(NyfilSettings.self, from: Data(#"{"fileTypes":{"md":true}}"#.utf8))
        precondition(partial.showRename && partial.showMove && partial.isEnabled(.markdown) && partial.isEnabled(.excel))

        print("Alle \(FileKind.allCases.count) filtyper, innhold, duplikater, parallelle opprettelser og innstillinger: OK")
    }
}
