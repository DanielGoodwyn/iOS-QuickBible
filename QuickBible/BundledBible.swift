import Foundation
#if canImport(FoundationXML)
import FoundationXML
#endif

/// Both installed editions are parsed once. Chapter lookup never uses the network.
final class BundledBible: NSObject, XMLParserDelegate {
    private(set) var chapters: [String: [Int: [String]]] = [:]
    private var book = ""
    private var chapter = 0
    private var field = ""
    private var text = ""
    private var valid = true

    enum LoadError: Error { case missingEdition, invalidEdition }
    static let installed: Result<[String: BundledBible], Error> = Result {
        var editions: [String: BundledBible] = [:]
        for (name, resource) in [("WEB", "web"), ("KJV", "kjv")] {
            guard let url = Bundle.main.url(forResource: resource, withExtension: "xml") else { throw LoadError.missingEdition }
            let bible = try BundledBible(data: Data(contentsOf: url))
            guard bible.chapters.count == 66, bible.chapterCount == 1189 else { throw LoadError.invalidEdition }
            if name == "KJV" && bible.verseCount != 31102 { throw LoadError.invalidEdition }
            editions[name] = bible
        }
        return editions
    }

    init(data: Data) throws {
        super.init()
        let parser = XMLParser(data: data)
        parser.delegate = self
        guard parser.parse(), valid, !chapters.isEmpty else { throw LoadError.invalidEdition }
    }

    var chapterCount: Int { chapters.values.reduce(0) { $0 + $1.count } }
    var verseCount: Int { chapters.values.reduce(0) { $0 + $1.values.reduce(0) { $0 + $1.count } } }
    private static func canonicalBook(_ name: String) -> String {
        name == "Psalm" ? "Psalms" : name
    }
    func verses(book: String, chapter: Int) -> [String] {
        chapters[Self.canonicalBook(book)]?[chapter] ?? []
    }

    static func validSelection(_ values: [String], verseCount: Int) -> [String] {
        var seen = Set<Int>()
        let valid = values.compactMap { value -> String? in
            guard let index = Int(value), index >= 0, index < verseCount,
                  seen.insert(index).inserted else { return nil }
            return String(index)
        }
        return valid.isEmpty ? ["x"] : valid
    }

    private func finishField() {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if field == "h" {
            book = Self.canonicalBook(value)
        } else if field == "c", let number = Int(value) {
            chapter = number
        } else if field == "v" {
            if value.isEmpty || book.isEmpty || chapter < 1 { valid = false }
            else { chapters[book, default: [:]][chapter, default: []].append(value) }
        }
        text = ""; field = ""
    }

    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String]) {
        if name == "book" { finishField(); book = ""; chapter = 0 }
        if ["h", "c", "v"].contains(name) {
            finishField()
            if name == "c" { chapter += 1 }
            field = name
        } else if name == "ve" { finishField() }
    }
    func parser(_ parser: XMLParser, foundCharacters string: String) { if !field.isEmpty { text += string } }
    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        // The existing WEB uses <v/>text<ve/>; KJV uses <v>text</v>.
        // A self-closing marker has no text yet, so wait for its following text.
        if name == field && !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { finishField() }
        if name == "book" { finishField() }
    }
}
