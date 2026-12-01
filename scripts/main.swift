import Foundation

let root = URL(fileURLWithPath: CommandLine.arguments[1])
let source = URL(fileURLWithPath: CommandLine.arguments[2])
let web = try BundledBible(data: Data(contentsOf: root.appendingPathComponent("web.xml")))
let kjv = try BundledBible(data: Data(contentsOf: root.appendingPathComponent("kjv.xml")))
precondition(web.chapters.count == 66 && web.chapterCount == 1189)
precondition(kjv.chapters.count == 66 && kjv.chapterCount == 1189 && kjv.verseCount == 31102)
for line in try String(contentsOf: source, encoding: .utf8).split(separator: "\n") {
    let fields = line.split(separator: "\t", maxSplits: 1)
    let reference = String(fields[0])
    let colon = reference.lastIndex(of: ":")!
    let space = reference[..<colon].lastIndex(of: " ")!
    let book = String(reference[..<space])
    let chapter = Int(reference[reference.index(after: space)..<colon])!
    let verse = Int(reference[reference.index(after: colon)...])!
    precondition(kjv.verses(book: book, chapter: chapter)[verse - 1] == "\(verse). \(fields[1])", reference)
}
let fragmented = try BundledBible(data: Data("<bible><book><h>Genesis</h><c>1</c><v>1. Alpha &amp; omega</v><v>2. Second</v></book></bible>".utf8))
precondition(fragmented.verses(book: "Genesis", chapter: 1) == ["1. Alpha & omega", "2. Second"])
precondition(web.verses(book: "John", chapter: 3)[15].contains("For God so loved the world"))
for (book, chapters) in web.chapters {
    for chapter in chapters.keys {
        precondition(!kjv.verses(book: book, chapter: chapter).isEmpty, "Reader lookup missing: \(book) \(chapter)")
    }
}
precondition(kjv.verses(book: "Psalms", chapter: 114)[0].contains("strange language"))
precondition(kjv.verses(book: "Psalm", chapter: 114) == kjv.verses(book: "Psalms", chapter: 114))
print("Every reader book/chapter resolves in KJV, including Psalms 114 and the Psalm alias.")
print("WEB: \(web.verseCount) verses, \(web.chapterCount) chapters. KJV: all \(kjv.verseCount) verses match the pinned source. XML character fragments preserved.")

precondition(BundledBible.validSelection(["15", "25", "x", "-1", "bad"], verseCount: web.verses(book: "Romans", chapter: 14).count) == ["15", "25"])
precondition(BundledBible.validSelection(["15", "25", "x", "-1", "bad"], verseCount: kjv.verses(book: "Romans", chapter: 14).count) == ["15"])
precondition(BundledBible.validSelection(["25"], verseCount: kjv.verses(book: "Romans", chapter: 14).count) == ["x"])
print("Verse selections remain valid when switching chapter versification.")
