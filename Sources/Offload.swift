import Foundation

// Offloading: a game's files go to a folder the player chooses, such as iCloud Drive, Dropbox, Google Drive or an external drive, and come back when wanted.
// Its tile, cover, play time and saves stay on this Mac. Docked uses no servers of its own: the cloud is the player's own folder.

// What to call the place a game was offloaded to
func offloadName(_ path: String) -> String {
    if let d = drive(of: path) { return d.name }
    if path.contains("/Library/Mobile Documents/") { return "iCloud Drive" }
    if let r = path.range(of: "/Library/CloudStorage/") {
        let what = path[r.upperBound...].split(separator: "/").first.map(String.init) ?? ""
        for (k, n) in [("Dropbox", "Dropbox"), ("GoogleDrive", "Google Drive"), ("OneDrive", "OneDrive"), ("Box", "Box"), ("iCloud", "iCloud Drive")] where what.hasPrefix(k) { return n }
        return what.split(separator: "-").first.map(String.init) ?? "the cloud"
    }
    return "your offload folder"
}

enum OffloadError: LocalizedError, Equatable {
    case gone(String), stalled(String), room(Int64, Int64), split(String, String)
    var errorDescription: String? {
        switch self {
        case .gone(let w): return "It isn't in \(w) any more."
        case .stalled(let w): return "\(w) stopped sending it. Check your internet connection and try again."
        case let .split(folder, why): return "\(why) Some of its files couldn't come back and are still in \(folder). Move them back beside the game to play it."
        case let .room(need, free): return "It needs \(byteText(need)) free on this Mac, and there is \(byteText(free))."
        }
    }
}

enum Offload {
    // Into its console's folder there. A game that comes as several files goes in a folder of its own, so it comes back whole.
    // Returns what was offloaded: the game, or its folder.
    static func send(_ game: URL, console: String, set: Bool, to root: URL) throws -> URL {
        let fm = FileManager.default, dir = Organize.folder(console, in: root)
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        let parts = set ? Organize.companions(game) : []
        if parts.isEmpty { let to = Organize.free(dir.appendingPathComponent(game.lastPathComponent)); try Organize.transfer(game, to: to, move: true); return to }
        let here = game.deletingLastPathComponent().standardizedFileURL, all = [game.standardizedFileURL] + parts
        let folder = Organize.free(dir.appendingPathComponent(game.deletingPathExtension().lastPathComponent, isDirectory: true))
        if !sameVolume(here, dir) { try Organize.ensureSpace(all.reduce(0) { $0 + folderSize($1) }, at: dir) }
        var done: [(URL, URL)] = []
        do {
            for f in all { let t = folder.appendingPathComponent(String(f.path.dropFirst(here.path.count + 1))); try Organize.transfer(f, to: t, move: true); done.append((f, t)) }
        } catch {
            var stuck = false, why: String?   // what had gone comes back; if some of it can't, the player is told where it is and why
            for (a, b) in done.reversed() { do { try Organize.transfer(b, to: a, move: true) } catch { stuck = true; if why == nil { why = error.localizedDescription } } }
            if stuck { throw OffloadError.split(folder.path, why ?? error.localizedDescription) }
            try? fm.removeItem(at: folder); throw error
        }
        return folder
    }

    // A copy of this game already in the offload folder (offloaded before, or put there by hand), so nothing needs to move.
    // Same name in its console's folder; a converted game whose title can be read there must also be the same game, and a game file the same size.
    static func already(_ game: URL, console: String, set: Bool, in root: URL, id: (URL) -> String? = titleID(of:)) -> URL? {
        let fm = FileManager.default, dir = Organize.folder(console, in: root)
        let own = game.pathExtension == "app" ? id(game)?.uppercased() : nil
        func size(_ u: URL) -> Int64? { (try? fm.attributesOfItem(atPath: u.path))?[.size] as? Int64 }
        func same(_ u: URL) -> Bool {
            guard Cloud.exists(u) else { return false }
            if let own { return id(u).map { $0.uppercased() == own } ?? true }   // only in iCloud, so its title can't be read yet: the name is enough
            if game.pathExtension == "app" { return true }
            guard let a = size(game), let b = size(u) else { return true }
            return a == b
        }
        if set, !Organize.companions(game).isEmpty {
            let folder = dir.appendingPathComponent(game.deletingPathExtension().lastPathComponent, isDirectory: true)
            return same(folder.appendingPathComponent(game.lastPathComponent)) ? folder : nil
        }
        let named = dir.appendingPathComponent(game.lastPathComponent)
        if same(named) { return named }
        guard let own else { return nil }   // a converted game renamed there is found by its title
        let apps = ((try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)) ?? []).filter { $0.pathExtension == "app" }
        return apps.first { id($0)?.uppercased() == own }
    }

    // The Docked Games folder for a chosen place. Choosing it, or a folder inside it (such as its Switch folder), means that one, so it never nests.
    static func home(_ u: URL) -> URL {
        let parts = u.standardizedFileURL.pathComponents
        if let i = parts.firstIndex(of: "Docked Games") { return URL(fileURLWithPath: NSString.path(withComponents: Array(parts[...i])), isDirectory: true) }
        return u.appendingPathComponent("Docked Games", isDirectory: true)
    }
    // A Docked Games folder in iCloud Drive, at its top or one folder down, for when Docked has no offload folder saved
    static func inICloud(_ drive: URL = URL(fileURLWithPath: NSHomeDirectory() + "/Library/Mobile Documents/com~apple~CloudDocs")) -> URL? {
        let fm = FileManager.default, top = drive.appendingPathComponent("Docked Games", isDirectory: true)
        if fm.fileExists(atPath: top.path) { return top }
        let dirs = (try? fm.contentsOfDirectory(at: drive, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)) ?? []
        return dirs.map { drive.appendingPathComponent($0.lastPathComponent, isDirectory: true).appendingPathComponent("Docked Games", isDirectory: true) }.first { fm.fileExists(atPath: $0.path) }
    }
    // Games an older Docked put in a Docked Games folder inside this one move up to where they belong. Returns each move, old path to new.
    static func flatten(_ root: URL) -> [String: String] {
        let fm = FileManager.default
        var moved: [String: String] = [:]
        func dirs(_ u: URL) -> [URL] { ((try? fm.contentsOfDirectory(at: u, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)) ?? []).map { u.appendingPathComponent($0.lastPathComponent) }.filter { var d: ObjCBool = false; return fm.fileExists(atPath: $0.path, isDirectory: &d) && d.boolValue && $0.pathExtension.isEmpty } }   // paths kept as given, not as the disk spells them
        let nested = ([root] + dirs(root)).map { $0.appendingPathComponent("Docked Games", isDirectory: true) }.filter { fm.fileExists(atPath: $0.path) }
        for n in nested {
            moved.merge(flatten(n)) { a, _ in a }
            for c in dirs(n) {
                let to = root.appendingPathComponent(c.lastPathComponent, isDirectory: true)
                try? fm.createDirectory(at: to, withIntermediateDirectories: true)
                for g in ((try? fm.contentsOfDirectory(at: c, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)) ?? []).map({ c.appendingPathComponent($0.lastPathComponent) }) {
                    let t = to.appendingPathComponent(g.lastPathComponent)
                    if !fm.fileExists(atPath: t.path), (try? fm.moveItem(at: g, to: t)) != nil { moved[g.path] = t.path }
                }
                if ((try? fm.contentsOfDirectory(atPath: c.path)) ?? []).allSatisfy({ $0.hasPrefix(".") }) { try? fm.removeItem(at: c) }
            }
            if ((try? fm.contentsOfDirectory(atPath: n.path)) ?? []).allSatisfy({ $0.hasPrefix(".") }) { try? fm.removeItem(at: n) }
        }
        return moved.mapValues { var v = $0; while let n = moved[v] { v = n }; return v }   // follow a game moved twice to where it ends
    }

    // Converted games in an offload folder that no record points to. Each one's home is its console's folder in the library.
    // A game kept only in iCloud is read from its small Info.plist, fetched alone if needed; `later` says some are still on the way.
    struct Lost: Equatable { var home: String, away: String, titleID: String }
    static func lost(in root: URL, known: Set<String>, home lib: URL, id: (URL) -> String? = titleID(of:)) -> (found: [Lost], later: Bool) {
        let fm = FileManager.default
        var r: [Lost] = [], later = false
        for c in (try? fm.contentsOfDirectory(at: root, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)) ?? [] {
            for a in (try? fm.contentsOfDirectory(at: c, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)) ?? [] where a.pathExtension == "app" && !known.contains(a.standardizedFileURL.path) {
                guard let t = id(a) else {
                    let plist = a.appendingPathComponent("Contents/Info.plist")
                    if fm.fileExists(atPath: Cloud.placeholder(plist).path) || (try? plist.resourceValues(forKeys: [.ubiquitousItemDownloadingStatusKey]))?.ubiquitousItemDownloadingStatus == .notDownloaded {
                        try? fm.startDownloadingUbiquitousItem(at: plist); later = true
                    }
                    continue
                }
                r.append(Lost(home: lib.appendingPathComponent(c.lastPathComponent, isDirectory: true).appendingPathComponent(a.lastPathComponent).path, away: a.standardizedFileURL.path, titleID: t))
            }
        }
        return (r.sorted { $0.home < $1.home }, later)
    }

    // Back to its place on this Mac
    static func bring(_ away: URL, home: URL) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: home.deletingLastPathComponent(), withIntermediateDirectories: true)
        if fm.fileExists(atPath: home.path) { throw PlaceError.taken(home.lastPathComponent) }
        var d: ObjCBool = false; _ = fm.fileExists(atPath: away.path, isDirectory: &d)
        guard d.boolValue, away.pathExtension.isEmpty, !home.pathExtension.isEmpty else { try Organize.transfer(away, to: home, move: true); return }
        // a folder of files that belong together: each goes back beside the game file
        let dir = home.deletingLastPathComponent(), items = try fm.contentsOfDirectory(at: away, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)
        for i in items where fm.fileExists(atPath: dir.appendingPathComponent(i.lastPathComponent).path) { throw PlaceError.taken(i.lastPathComponent) }
        if !sameVolume(away, dir) { try Organize.ensureSpace(items.reduce(0) { $0 + folderSize($1) }, at: dir) }
        for i in items { try Organize.transfer(i, to: dir.appendingPathComponent(i.lastPathComponent), move: true) }
        try? fm.removeItem(at: away)
    }
}

// Files kept in the cloud, which may be on this Mac or only in the cloud until asked for
enum Cloud {
    private static let keys: Set<URLResourceKey> = [.isUbiquitousItemKey, .ubiquitousItemDownloadingStatusKey, .fileSizeKey, .totalFileAllocatedSizeKey, .isRegularFileKey]

    // An older macOS shows a file that is only in iCloud as a hidden ".name.icloud" beside where it would be
    static func placeholder(_ u: URL) -> URL { u.deletingLastPathComponent().appendingPathComponent("." + u.lastPathComponent + ".icloud") }
    static func exists(_ u: URL) -> Bool { FileManager.default.fileExists(atPath: u.path) || FileManager.default.fileExists(atPath: placeholder(u).path) }

    // What under u is still only in the cloud, and how many bytes of it are not here yet
    static func waiting(_ u: URL) -> (files: [URL], left: Int64) {
        let fm = FileManager.default
        var files: [URL] = [], left: Int64 = 0
        func look(_ f: URL) {
            let n = f.lastPathComponent
            if n.hasPrefix("."), n.hasSuffix(".icloud") { files.append(f.deletingLastPathComponent().appendingPathComponent(String(n.dropFirst().dropLast(7)))); return }
            guard let v = try? f.resourceValues(forKeys: keys), v.isRegularFile == true, v.isUbiquitousItem == true, let s = v.ubiquitousItemDownloadingStatus, s != .current else { return }
            files.append(f); left += max(0, Int64(v.fileSize ?? 0) - Int64(v.totalFileAllocatedSize ?? 0))
        }
        if !fm.fileExists(atPath: u.path) { if fm.fileExists(atPath: placeholder(u).path) { look(placeholder(u)) }; return (files, left) }
        look(u)
        if let e = fm.enumerator(at: u, includingPropertiesForKeys: Array(keys)) { for case let f as URL in e { look(f) } }
        return (files, left)
    }

    // Brings everything under u onto this Mac, telling how far along it is (0 to 1). Gives up when nothing arrives for three minutes.
    static func fetch(_ u: URL, from name: String, progress: (Double) -> Void) throws {
        var w = waiting(u)
        guard !w.files.isEmpty else { return }
        let fm = FileManager.default, total = max(w.left, 1)
        for f in w.files { try? fm.startDownloadingUbiquitousItem(at: f) }
        try? fm.startDownloadingUbiquitousItem(at: u)
        var last = (w.files.count, w.left), still = Date()
        progress(0)
        while true {
            Thread.sleep(forTimeInterval: 1)
            w = waiting(u)
            if w.files.isEmpty { progress(1); return }
            progress(min(0.99, Double(total - w.left) / Double(total)))
            if (w.files.count, w.left) != last { last = (w.files.count, w.left); still = Date() }
            else if Date().timeIntervalSince(still) > 180 { throw OffloadError.stalled(name) }
        }
    }

    // Asks the cloud folder to keep it only in the cloud, which frees the room here. This works once it has been uploaded, so it is tried again later.
    @discardableResult static func evict(_ u: URL) -> Bool {
        guard (try? u.resourceValues(forKeys: [.isUbiquitousItemKey]))?.isUbiquitousItem == true else { return false }
        return (try? FileManager.default.evictUbiquitousItem(at: u)) != nil
    }
}
