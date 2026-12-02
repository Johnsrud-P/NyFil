import Foundation

@main
struct RenameCheck {
    static func main() throws {
        let resources = Bundle(path: CommandLine.arguments[1])!
        let directory = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
        let first = try FileKind.excel.create(in: directory, resources: resources)
        let original = try Data(contentsOf: first)

        for name in ["", "   ", "/", "mappe/fil", "Hei:der", "Hei\nder", ".xlsx", ".."] {
            do {
                _ = try FileKind.excel.rename(first, to: name)
                fatalError("Ugyldig filnavn ble godkjent: \(name)")
            } catch FileNameError.invalidName {}
        }

        let unchanged = try FileKind.excel.rename(first, to: first.deletingPathExtension().lastPathComponent)
        assert(unchanged == first)
        let renamed = try FileKind.excel.rename(first, to: "Budsjett for Ålesund.XLSX")
        let renamedData = try Data(contentsOf: renamed)
        assert(renamed.lastPathComponent == "Budsjett for Ålesund.xlsx")
        assert(renamedData == original)
        assert(!FileManager.default.fileExists(atPath: first.path))

        let existing = directory.appendingPathComponent("Eksisterende.xlsx")
        try Data("behold meg".utf8).write(to: existing)
        do {
            _ = try FileKind.excel.rename(renamed, to: "Eksisterende")
            fatalError("Eksisterende fil ble overskrevet")
        } catch let error as CocoaError where error.code == .fileWriteFileExists {
            let existingData = try Data(contentsOf: existing)
            assert(String(data: existingData, encoding: .utf8) == "behold meg")
            assert(FileManager.default.fileExists(atPath: renamed.path))
        }

        let caseOnly = try FileKind.excel.rename(renamed, to: "budsjett for Ålesund")
        let entries = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        assert(entries.contains(caseOnly.lastPathComponent))

        // Endre navn på vilkårlige filer og mapper.
        let photo = directory.appendingPathComponent("Ferie.JPG")
        try Data("bilde".utf8).write(to: photo)
        assert(FileRenamer.editableName(of: photo) == "Ferie")
        let photoRenamed = try FileRenamer.rename(photo, to: "Sommer 2026")
        assert(photoRenamed.lastPathComponent == "Sommer 2026.JPG")
        let photoAgain = try FileRenamer.rename(photoRenamed, to: "Sommer.jpg")
        assert(photoAgain.lastPathComponent == "Sommer.JPG")
        let photoData = try Data(contentsOf: photoAgain)
        assert(photoData == Data("bilde".utf8))

        let folder = directory.appendingPathComponent("Prosjekt.v2", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        assert(FileRenamer.editableName(of: folder) == "Prosjekt.v2")
        let folderRenamed = try FileRenamer.rename(folder, to: "Prosjekt v3")
        assert(folderRenamed.lastPathComponent == "Prosjekt v3")

        let plain = directory.appendingPathComponent("Makefile")
        try Data().write(to: plain)
        let plainRenamed = try FileRenamer.rename(plain, to: "Byggfil")
        assert(plainRenamed.lastPathComponent == "Byggfil")
        let busy = directory.appendingPathComponent("Opptatt.JPG")
        try Data("ikke rør".utf8).write(to: busy)
        do {
            _ = try FileRenamer.rename(photoAgain, to: "Opptatt")
            fatalError("Eksisterende bilde ble overskrevet")
        } catch let error as CocoaError where error.code == .fileWriteFileExists {
            let busyData = try Data(contentsOf: busy)
            assert(busyData == Data("ikke rør".utf8))
            assert(FileManager.default.fileExists(atPath: photoAgain.path))
        }

        print(caseOnly.path)
    }
}
