import Foundation
import Darwin

/// Hva som vises i NyFil-menyen. Lagres i en fil i den ekte hjemmemappen, slik at
/// NyFil-vinduet skriver og den sandkassede Finder-utvidelsen leser samme innstillinger.
struct NyfilSettings: Codable, Equatable {
    /// Filendelse → på/av. Filtyper som mangler, bruker `FileKind.enabledByDefault`.
    var fileTypes: [String: Bool] = [:]
    var showRename = true
    var showMove = true
    var showCopyPath = true

    init() {}

    /// Tåler at felt mangler, slik at eldre eller nyere innstillingsfiler fortsatt kan leses.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        fileTypes = try c.decodeIfPresent([String: Bool].self, forKey: .fileTypes) ?? [:]
        showRename = try c.decodeIfPresent(Bool.self, forKey: .showRename) ?? true
        showMove = try c.decodeIfPresent(Bool.self, forKey: .showMove) ?? true
        showCopyPath = try c.decodeIfPresent(Bool.self, forKey: .showCopyPath) ?? true
    }

    func isEnabled(_ kind: FileKind) -> Bool {
        fileTypes[kind.fileExtension] ?? kind.enabledByDefault
    }

    mutating func set(_ kind: FileKind, enabled: Bool) {
        fileTypes[kind.fileExtension] = enabled
    }

    var enabledKinds: [FileKind] {
        FileKind.allCases.filter(isEnabled)
    }

    static var storeURL: URL {
        var home = NSHomeDirectory()
        if let account = getpwuid(getuid()), let dir = account.pointee.pw_dir {
            home = String(cString: dir)
        }
        return URL(fileURLWithPath: home, isDirectory: true)
            .appendingPathComponent("Library/Application Support/NyFil/innstillinger.json")
    }

    static func load() -> NyfilSettings {
        guard let data = try? Data(contentsOf: storeURL),
              let settings = try? JSONDecoder().decode(NyfilSettings.self, from: data) else {
            return NyfilSettings()
        }
        return settings
    }

    func save() {
        do {
            try FileManager.default.createDirectory(at: Self.storeURL.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(self).write(to: Self.storeURL, options: .atomic)
        } catch {
            NSLog("NyFil kunne ikke lagre innstillingene: %@", error.localizedDescription)
        }
    }
}
