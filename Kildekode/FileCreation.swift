import Foundation
import Darwin

enum FileNameError: LocalizedError {
    case invalidName

    var errorDescription: String? {
        "Skriv et filnavn uten skråstrek, kolon eller linjeskift."
    }
}

enum FileKind: Int, CaseIterable {
    case excel, word, powerPoint, text, markdown, csv, rtf, html, json

    var title: String {
        switch self {
        case .excel: "Excel-arbeidsbok (.xlsx)"
        case .word: "Word-dokument (.docx)"
        case .powerPoint: "PowerPoint-presentasjon (.pptx)"
        case .text: "Tekstfil (.txt)"
        case .markdown: "Markdown-fil (.md)"
        case .csv: "CSV-fil (.csv)"
        case .rtf: "RTF-dokument (.rtf)"
        case .html: "HTML-fil (.html)"
        case .json: "JSON-fil (.json)"
        }
    }

    /// Kort navn til avkrysningene i NyFil-vinduet.
    var shortTitle: String {
        switch self {
        case .excel: "Excel"
        case .word: "Word"
        case .powerPoint: "PowerPoint"
        case .text: "Tekst (.txt)"
        case .markdown: "Markdown (.md)"
        case .csv: "CSV (.csv)"
        case .rtf: "RTF (.rtf)"
        case .html: "HTML (.html)"
        case .json: "JSON (.json)"
        }
    }

    var filename: String {
        switch self {
        case .excel: "Ny Excel-arbeidsbok"
        case .word: "Nytt Word-dokument"
        case .powerPoint: "Ny PowerPoint-presentasjon"
        case .text: "Ny tekstfil"
        case .markdown: "Ny Markdown-fil"
        case .csv: "Ny CSV-fil"
        case .rtf: "Nytt RTF-dokument"
        case .html: "Ny HTML-fil"
        case .json: "Ny JSON-fil"
        }
    }

    var fileExtension: String {
        switch self {
        case .excel: "xlsx"
        case .word: "docx"
        case .powerPoint: "pptx"
        case .text: "txt"
        case .markdown: "md"
        case .csv: "csv"
        case .rtf: "rtf"
        case .html: "html"
        case .json: "json"
        }
    }

    /// De fire opprinnelige filtypene vises som standard. De nye slås på i NyFil-vinduet.
    var enabledByDefault: Bool {
        switch self {
        case .excel, .word, .powerPoint, .text: true
        default: false
        }
    }

    /// Innholdet i en ny fil. Office-filer kopieres fra maler i utvidelsen.
    func content(resources: Bundle) throws -> Data {
        switch self {
        case .excel, .word, .powerPoint:
            guard let template = resources.url(forResource: "Tom", withExtension: fileExtension) else {
                throw CocoaError(.fileNoSuchFile)
            }
            return try Data(contentsOf: template)
        case .text, .markdown, .csv:
            return Data()
        case .rtf:
            return Data("{\\rtf1\\ansi\\ansicpg1252\\deff0{\\fonttbl{\\f0 Helvetica;}}\\f0\\fs24 }\n".utf8)
        case .html:
            return Data("""
            <!doctype html>
            <html lang="nb">
            <head>
              <meta charset="utf-8">
              <title></title>
            </head>
            <body>

            </body>
            </html>

            """.utf8)
        case .json:
            return Data("{}\n".utf8)
        }
    }

    func rename(_ file: URL, to proposedName: String) throws -> URL {
        try FileRenamer.rename(file, to: proposedName, keepingExtension: fileExtension)
    }

    func create(in directory: URL, resources: Bundle) throws -> URL {
        let content = try content(resources: resources)

        var number = 1
        while true {
            let name = number == 1 ? filename : "\(filename) \(number)"
            let destination = directory.appendingPathComponent("\(name).\(fileExtension)", isDirectory: false)
            let descriptor = destination.withUnsafeFileSystemRepresentation { path in
                open(path!, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC, 0o666)
            }
            if descriptor == -1 {
                let error = errno
                if error == EEXIST {
                    number += 1
                    continue
                }
                throw NSError(domain: NSPOSIXErrorDomain, code: Int(error))
            }

            let handle = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
            do {
                try handle.write(contentsOf: content)
                try handle.close()
                return destination
            } catch {
                try? handle.close()
                try? FileManager.default.removeItem(at: destination)
                throw error
            }
        }
    }
}

/// Gir nytt navn til en fil eller mappe. Filendelsen beholdes alltid, og en
/// eksisterende fil blir aldri overskrevet.
enum FileRenamer {
    /// Filendelsen som skal beholdes: tom for vanlige mapper, ellers filens egen.
    static func keptExtension(of file: URL) -> String {
        let values = try? file.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey])
        let plainFolder = values?.isDirectory == true && values?.isPackage != true
        return plainFolder ? "" : file.pathExtension
    }

    /// Navnet som vises i dialogen, uten filendelsen.
    static func editableName(of file: URL) -> String {
        let ext = keptExtension(of: file)
        let name = file.lastPathComponent
        return ext.isEmpty ? name : String(name.dropLast(ext.count + 1))
    }

    static func rename(_ file: URL, to proposedName: String) throws -> URL {
        try rename(file, to: proposedName, keepingExtension: keptExtension(of: file))
    }

    static func rename(_ file: URL, to proposedName: String, keepingExtension ext: String) throws -> URL {
        var name = proposedName.trimmingCharacters(in: .whitespacesAndNewlines)
        let suffix = ext.isEmpty ? "" : ".\(ext)"
        if !suffix.isEmpty, name.lowercased().hasSuffix(suffix.lowercased()) {
            name = String(name.dropLast(suffix.count)).trimmingCharacters(in: .whitespaces)
        }
        let invalidCharacters = CharacterSet(charactersIn: "/:\u{0000}").union(.newlines)
        guard !name.isEmpty, name != ".", name != "..",
              name.rangeOfCharacter(from: invalidCharacters) == nil else {
            throw FileNameError.invalidName
        }

        let newName = name + suffix
        guard file.lastPathComponent.utf8.elementsEqual(newName.utf8) == false else { return file }
        let destination = file.deletingLastPathComponent().appendingPathComponent(newName)
        try FileManager.default.moveItem(at: file, to: destination)
        return destination
    }
}
