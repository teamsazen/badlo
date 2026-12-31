import Foundation
import Testing
@testable import Badlo

/// Behaves like another app's text field: shows only nearby text and applies edits a moment later.
@MainActor
final class FakeField: EditableField {
    var text: [Character]
    var cursor: Int
    var window: Int
    var canMove = true
    private var shown: (String, String) = ("", "")

    init(_ text: String, cursor: Int? = nil, window: Int = 50) {
        self.text = Array(text)
        self.cursor = cursor ?? self.text.count
        self.window = window
        show()
    }
    var before: String { shown.0 }
    var after: String { shown.1 }
    var selection: String { "" }
    var string: String { String(text) }

    /// Like iOS: never past the current line, and never more than `window` characters.
    private func show() {
        let left = text[max(0, cursor - window)..<cursor], right = text[cursor..<min(text.count, cursor + window)]
        shown = (String(left.split(separator: "\n", omittingEmptySubsequences: false).last ?? []),
                 String(right.split(separator: "\n", omittingEmptySubsequences: false).first ?? []))
    }
    private func showLater() {
        Task { try? await Task.sleep(for: .milliseconds(30)); show() }
    }
    /// Like iOS after a pause: no text until the cursor moves.
    func goStale() { shown = ("", "") }
    func moveCursor(by characters: Int) {
        if canMove { cursor = min(max(0, cursor + characters), text.count) }
        showLater()
    }
    func insert(_ new: String) {
        text.insert(contentsOf: Array(new), at: cursor)
        cursor += new.count
        showLater()
    }
    func deleteBackward() {
        if cursor > 0 { text.remove(at: cursor - 1); cursor -= 1 }
        showLater()
    }
}

@MainActor @Suite(.serialized)
struct ConversionTests {
    private func open(_ field: FakeField, forgets: Bool = true, _ convert: @escaping @Sendable (String) async throws -> String) async -> (ConversionModel, Bool) {
        if forgets { ConversionModel.forget() }
        let model = ConversionModel()
        var finished = false
        model.field = field
        model.finish = { finished = true }
        model.convert = convert
        model.keyboardOpened()
        await model.wait()
        return (model, finished)
    }

    @Test(arguments: [nil, 0, 7]) func replacesLongMultilineTextFromAnyCursor(cursor: Int?) async {
        let original = "yar kal nahi aa sakta 👨‍👩‍👧 ammi ki tabiyat theek nahi\n\nphir baat krte hain " + String(repeating: "acha ", count: 40) + "bye"
        let field = FakeField(original, cursor: cursor)
        let (_, finished) = await open(field) { $0 == original ? "ok" : "WRONG INPUT: \($0)" }
        #expect(field.string == "ok")
        #expect(finished)
    }

    @Test func undoAndRedoWorkWithoutAskingClaudeAgain() async {
        let original = "kese ho 👨‍👩‍👧\nkal milte hain"
        let field = FakeField(original)
        _ = await open(field) { _ in "how are you\nsee you tomorrow" }
        try? await Task.sleep(for: .milliseconds(60))
        let (model, finished) = await open(field, forgets: false) { _ in Issue.record("must not send"); return "" }
        #expect(model.phase == .converted)
        #expect(!finished)
        for _ in 0..<2 {
            #expect(model.canUndo && !model.canRedo)
            model.undo()
            await model.wait()
            #expect(field.string == original)
            try? await Task.sleep(for: .milliseconds(60))
            #expect(model.canRedo && !model.canUndo)
            field.goStale()
            model.redo()
            await model.wait()
            #expect(field.string == "how are you\nsee you tomorrow")
            try? await Task.sleep(for: .milliseconds(60))
        }
        model.undo()
        await model.wait()
        try? await Task.sleep(for: .milliseconds(60))
        let (reopened, _) = await open(field, forgets: false) { _ in Issue.record("must not send"); return "" }
        #expect(reopened.phase == .original)
        #expect(reopened.canRedo)
    }

    @Test func draftInsideTheAppUndoesAndRedoes() async {
        ConversionModel.forget()
        let draft = Draft(), model = ConversionModel()
        draft.text = "pehli line\ndoosri"
        model.field = draft
        model.convert = { _ in "first line\nsecond" }
        model.convertNow()
        await model.wait()
        #expect(draft.text == "first line\nsecond")
        model.undo()
        await model.wait()
        #expect(draft.text == "pehli line\ndoosri")
        model.redo()
        await model.wait()
        #expect(draft.text == "first line\nsecond")
    }

    @Test func failureLeavesTextAlone() async {
        let field = FakeField("kal milte hain")
        let (model, finished) = await open(field) { _ in throw ConversionError.offline }
        #expect(field.string == "kal milte hain")
        #expect(!finished)
        #expect(model.phase == .failed(ConversionError.offline.localizedDescription))
    }

    @Test func textChangedMeanwhileIsNotDeleted() async {
        let field = FakeField("pehla message")
        let (_, finished) = await open(field) { _ in
            await MainActor.run { field.insert(" aur kuch") }
            try await Task.sleep(for: .milliseconds(80))
            return "first message"
        }
        #expect(field.string == "pehla message aur kuch")
        #expect(!finished)
    }

    @Test func appThatBlocksCursorMovesStillWorks() async {
        let field = FakeField("theek he", window: 200)
        field.canMove = false
        _ = await open(field) { "\($0)!" }
        #expect(field.string == "theek he!")
    }

    @Test func emptyFieldSendsNothing() async {
        let field = FakeField("")
        let (model, finished) = await open(field) { _ in Issue.record("must not send"); return "" }
        #expect(model.phase == .idle)
        #expect(!finished)
        #expect(field.string.isEmpty)
    }

    @Test func readsClaudeReplies() throws {
        let good = #"{"content":[{"type":"thinking","thinking":""},{"type":"text","text":" Hi there "}],"stop_reason":"end_turn"}"#
        #expect(try ClaudeClient.parse(Data(good.utf8), status: 200) == "Hi there")
        let cut = #"{"content":[{"type":"text","text":"Hi"}],"stop_reason":"max_tokens"}"#
        #expect(throws: ConversionError.incomplete) { try ClaudeClient.parse(Data(cut.utf8), status: 200) }
        let refusal = #"{"content":[],"stop_reason":"refusal"}"#
        #expect(throws: ConversionError.declined) { try ClaudeClient.parse(Data(refusal.utf8), status: 200) }
        let poor = #"{"type":"error","error":{"type":"invalid_request_error","message":"Your credit balance is too low to access the Anthropic API."}}"#
        #expect(throws: ConversionError.noCredits) { try ClaudeClient.parse(Data(poor.utf8), status: 400) }
        #expect(throws: ConversionError.keyRejected) { try ClaudeClient.parse(Data("{}".utf8), status: 401) }
    }

    @Test func realServerRejectsABadKeyCleanly() async {
        await #expect(throws: ConversionError.keyRejected) { try await ClaudeClient(key: "not-a-real-key").english(from: "salam") }
    }

    @Test func keySurvivesInKeychain() {
        guard ClaudeKey.load() == nil else { return } // never touch a real key
        #expect(ClaudeKey.save("test"))
        #expect(ClaudeKey.load() == "test")
        ClaudeKey.delete()
        #expect(ClaudeKey.load() == nil)
    }
}
