import SwiftUI

struct HelpTopic: Identifiable {
    var id: String { title }
    var title: String, symbol: String, lines: [String]
}

let helpTopics: [HelpTopic] = [
    HelpTopic(title: "What you need", symbol: "checklist", lines: [
        "A game you own and dumped yourself. Docked reads .nsp, .xci, .nsz, .xcz and .nup files, and dump folders.",
        "For .nsp, .xci, .nsz and .xcz: the prod.keys file from your own Switch. A .nup file or dump folder needs no keys.",
        "Free space of about twice the game's size, plus 10 GB.",
    ]),
    HelpTopic(title: "Convert a game", symbol: "square.and.arrow.down", lines: [
        "1. Drop the game in the window, then add its update and DLC. Nothing starts yet.",
        "2. Check the list, then choose Convert. If asked, pick your prod.keys file. To play with friends online, turn on Enable multiplayer - experimental.",
        "3. The first time takes 10 to 60 minutes. Keep your Mac plugged in with the lid open.",
        "4. When it's done, the game shows up in your library. Double-click it, or press Play, to start.",
        "To add an update or DLC later, choose Add Update or DLC from the game's ••• menu or the File menu. Your save stays.",
        "Pick where the game goes before you convert, or later with Move to Folder in its ••• menu. Move games with Docked so they stay in your library.",
        "Add more games while one converts. They wait in line and start on their own, even after you quit.",
        "Want to play while a game converts? Before you start it, open More options and set Conversion speed to Balanced or Background. It's slower, but the game comes out the same. Settings > Converting sets this for future games.",
        "To free space, choose Clean Up from a game's ••• menu or in Settings. Deleting an original file in Finder alone won't free its space, because Docked keeps a link to it.",
    ]),
    HelpTopic(title: "Your library", symbol: "books.vertical", lines: [
        "Docked keeps games in one library folder, sorted by console. Choose where it lives, even on an external drive, in Settings > Library.",
        "To bring in games you already have, choose File > Find Games on This Mac. It finds games from Docked, OpenEmu, RetroArch and Ryujinx. Look in Another Folder checks any folder or drive.",
        "You can also drop games or whole folders in the window. Docked asks whether to copy them into the library, move them, or leave them where they are. Tick Don't ask again to remember your answer.",
        "Watched folders (Settings > Library) add new games on their own. Handy for a drive full of games: plug it in and they're there.",
        "Games on an unplugged drive stay in your library, marked as not connected. If you moved a game yourself, choose Locate from its ••• menu.",
        "Organize Library, in the File menu, shows you a list, then moves games into Docked's folders. Saves go with them. Games you keep elsewhere are never moved.",
    ]),
    HelpTopic(title: "About prod.keys", symbol: "key", lines: [
        "They belong to the Switch system, not to a game. One file works for many games.",
        "They need to be at least as new as the game. If a new game or update won't unlock, update your Switch and dump your keys again.",
        "Keep this file private, since some keys are unique to your console. Docked remembers where it is and never copies it. Put it in the Docked folder in your home folder and Docked finds it on its own.",
    ]),
    HelpTopic(title: "Play", symbol: "gamecontroller", lines: [
        "Controllers work best. Pair yours in System Settings > Bluetooth before you start the game.",
        "Keyboard: WASD moves, Shift and the arrow keys turn the camera, the arrow keys alone are the D-pad.",
        "J K U I are A B X Y. Q E are L R. Z C are ZL ZR. Return is +, Tab is −, F and G press the sticks, Space shakes.",
        "Move around with a controller or the arrow keys: A or Return opens a game's details, and again plays it. B or Escape goes back, L and R change section.",
        "To add theme music, drop a sound file on a game or use Choose Theme Music in its details. It plays while the game is selected. Turn it off everywhere with Theme music in Settings.",
        "A smart collection fills itself. Choose + beside Collections, then New Smart Collection.",
        "Docked opens filling the screen and checks for a new version at launch. You can turn both off in Settings.",
        "Pick a theme in Settings > General. Docked keeps its own look, whatever your Mac's light or dark setting.",
        "To change a cover, drop a picture on the game or use Choose Cover in its ••• menu. Switch between covers and icons in Settings.",
        "Docked can find covers, years and descriptions for games from other consoles if you say yes the first time. Wrong match? Choose Find Details Again from the game's ••• menu. Turn this off with Find covers and details in Settings.",
        "With Find covers and details on, converted games get a critic score, popularity, year and genre. Find Details looks them up again. Edit Metadata lets you pick the right Wikidata page, and your pick sticks.",
        "Full screen: Control-Command-F. Quit: Command-Q, or hold the controller's Home button for 2 seconds. Save in the game first.",
        "Open a game's ••• menu and choose Play with Settings to change frame rate, resolution or language.",
    ]),
    HelpTopic(title: "Couch Mode", symbol: "tv", lines: [
        "Couch Mode fills the screen for playing from the sofa. The selected game shows big at the top, with your shelves below.",
        "Left and right move along a shelf. Up and down switch shelves, and LB and RB (or Shift-Tab and Tab) jump between them. A or Return opens the game's page, with Play, Favorite and a More Like This shelf. Menu or Space plays right away. Y or F favorites a game. B or Escape goes back, then leaves Couch Mode.",
        "Some shelves fill themselves from details already on this Mac: Critically Acclaimed, Best of each decade, Hidden Gems, Not Played Yet and Rediscover. Shelves with only a few games stay hidden.",
        "After 45 seconds without input, the shelves fade and only the game's art stays. Move the mouse or press any button to bring them back. That press does nothing else.",
    ]),
    HelpTopic(title: "iPhone and iPad", symbol: "iphone", lines: [
        "When you add a game, choose iPhone or iPad beside Make it for. Then choose how to install it.",
        "Needs an \(phoneNeeds)",
        "Xcode: Docked prepares a project, then Xcode signs it with your Apple account and installs it. Steps are in Settings > Converting. If Xcode asks you to prepare the game again, add it again in Docked.",
        ".ipa file: Docked saves it in the iPhone folder inside the Docked folder. Install it with a sideloading tool such as AltStore or Sideloadly. Many can't handle files this big.",
        "With a free Apple account, apps stop opening after 7 days and have to be renewed.",
    ]),
    HelpTopic(title: "If something goes wrong", symbol: "wrench.and.screwdriver", lines: [
        "Conversion stopped? Choose Details to see why. Adding the same game again picks up where it stopped.",
        "\"Nobody has tested this game yet\": Docked makes a best guess, and the game may not start.",
        "Some games can't work at all, such as older 32-bit games. Online play and amiibo aren't supported.",
        "Game opens and closes right away? Its log is in your Library folder, under Logs > nxnative.",
        "Low on space? Choose Clean Up in Settings > Converting. Your games and saves stay.",
    ]),
]

struct HelpView: View {
    private let look = style
    @Environment(\.dismiss) var dismiss
    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("How to Use Docked").font(.title2.weight(.semibold))
                    ForEach(helpTopics) { t in
                        VStack(alignment: .leading, spacing: 6) {
                            Label { Text(t.title) } icon: { Image(systemName: t.symbol).foregroundStyle(style.accent) }.font(.headline)
                            ForEach(t.lines, id: \.self) { Text($0).fixedSize(horizontal: false, vertical: true).textSelection(.enabled) }
                        }
                    }
                }.padding(24).frame(maxWidth: .infinity, alignment: .leading)
            }
            Divider()
            HStack { Spacer(); Button("Done") { dismiss() }.keyboardShortcut(.defaultAction).tint(style.button) }.padding(16)
        }.frame(width: 560, height: 520).background(AllowQuit()).background(Backdrop())
    }
}
