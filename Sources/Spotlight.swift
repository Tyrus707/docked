import AppKit
import CoreSpotlight
import UniformTypeIdentifiers

// Games in Spotlight: type a game's name and press Return, and it opens through Docked (so its play time counts).
extension Model {
    func refreshSpotlight() {
        let on = spotlight, list = on ? games.filter { !$0.missing && $0.away == nil } : []
        let sig = list.map { $0.id + "|" + $0.name }.joined(separator: "\n")
        guard sig != spotlightSig else { return }; spotlightSig = sig
        let items = list.map { g -> CSSearchableItem in
            let a = CSSearchableItemAttributeSet(contentType: UTType.application)
            a.title = g.name; a.displayName = g.name
            a.contentDescription = "Play in Docked · " + consoleName(g.rom?.console ?? consoleOf(g.titleID))
            a.keywords = [consoleName(g.rom?.console ?? consoleOf(g.titleID)), "game", "Docked"]
            return CSSearchableItem(uniqueIdentifier: g.id, domainIdentifier: "games", attributeSet: a)
        }
        let index = CSSearchableIndex.default()
        index.deleteSearchableItems(withDomainIdentifiers: ["games"]) { _ in if !items.isEmpty { index.indexSearchableItems(items) { _ in } } }
    }
    // A Spotlight result, or a docked:// link
    func openSpotlight(_ a: NSUserActivity) {
        guard let id = a.userInfo?[CSSearchableItemActivityIdentifier] as? String, let g = games.first(where: { $0.id == id }) else { return }
        select(g); play(g)
    }
    func open(_ u: URL) {
        guard let l = DockedLink.parse(u) else { tell("Docked doesn't know that link.", good: false); return }
        switch l {
        case let .play(id, name):
            guard let g = gameFor(id: id, name: name, in: games) else { tell("No game in your library matches \(name ?? id ?? "that").", good: false); return }
            select(g); play(g)
        case .resume:
            guard let g = games.filter({ !$0.missing }).max(by: { (library.entry($0.titleID).lastPlayed ?? .distantPast) < (library.entry($1.titleID).lastPlayed ?? .distantPast) }), library.entry(g.titleID).lastPlayed != nil else { tell("You haven't played anything yet.", good: false); return }
            select(g); play(g)
        case .couch: if !couch { toggleCouch() }
        case .health: checkHealth()
        case let .join(i): joinOnline(i)
        }
    }
    func copyLink(_ g: Game) {
        NSPasteboard.general.clearContents(); NSPasteboard.general.setString(DockedLink.play(g.titleID), forType: .string)
        tell("Link copied. In Shortcuts, use Open URLs with it to start \(g.name) from anywhere.")
    }
}


// TV streaming was taken out of Docked in 1.15. Once, after updating: quit Docked's own Sunshine if it's running,
// and delete the copy Docked downloaded, its settings and its password. A Sunshine the player installed themselves is left alone.
func clearTVStreaming() {
    let d = UserDefaults.standard, dir = URL(fileURLWithPath: NSHomeDirectory() + "/Library/Application Support/Docked/Streaming")
    guard d.dictionaryRepresentation().keys.contains(where: { $0.hasPrefix("streaming.") }) || FileManager.default.fileExists(atPath: dir.path) else { return }
    for a in NSRunningApplication.runningApplications(withBundleIdentifier: "dev.lizardbyte.app.Sunshine") where a.bundleURL?.path.hasPrefix(dir.path) == true { a.forceTerminate() }
    try? FileManager.default.removeItem(at: dir)
    for k in d.dictionaryRepresentation().keys where k.hasPrefix("streaming.") { d.removeObject(forKey: k) }
    for account in ["user", "password"] { Keychain.set(nil, service: "Docked TV Streaming", account: account) }
}
