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
        #expect(try ClaudeService().parse(Data(good.utf8), status: 200) == " Hi there ")
        let cut = #"{"content":[{"type":"text","text":"Hi"}],"stop_reason":"max_tokens"}"#
        #expect(throws: ConversionError.incomplete) { try ClaudeService().parse(Data(cut.utf8), status: 200) }
        let refusal = #"{"content":[],"stop_reason":"refusal"}"#
        #expect(throws: ConversionError.declined) { try ClaudeService().parse(Data(refusal.utf8), status: 200) }
        let poor = #"{"type":"error","error":{"type":"invalid_request_error","message":"Your credit balance is too low to access the Anthropic API."}}"#
        #expect(throws: ConversionError.noCredits) { try ClaudeService().parse(Data(poor.utf8), status: 400) }
        #expect(throws: ConversionError.keyRejected) { try ClaudeService().parse(Data("{}".utf8), status: 401) }
    }

    @Test func readsOpenAIReplies() throws {
        func parse(_ json: String, _ status: Int = 200) throws -> String { try OpenAIService().parse(Data(json.utf8), status: status) }
        let good = #"{"status":"completed","incomplete_details":null,"output":[{"type":"reasoning","summary":[]},{"type":"message","content":[{"type":"output_text","text":"Hi there"}]}]}"#
        #expect(try parse(good) == "Hi there")
        let cut = #"{"status":"incomplete","incomplete_details":{"reason":"max_output_tokens"},"output":[]}"#
        #expect(throws: ConversionError.incomplete) { try parse(cut) }
        let refusal = #"{"status":"completed","output":[{"type":"message","content":[{"type":"refusal","refusal":"No"}]}]}"#
        #expect(throws: ConversionError.declined) { try parse(refusal) }
        let poor = #"{"error":{"message":"No credits","type":"insufficient_quota","code":"credit_balance_exhausted"}}"#
        #expect(throws: ConversionError.noCredits) { try parse(poor, 429) }
        let fast = #"{"error":{"message":"Slow down","type":"requests","code":"rate_limit_exceeded"}}"#
        #expect(throws: ConversionError.busy) { try parse(fast, 429) }
        #expect(throws: ConversionError.keyRejected) { try parse("{}", 401) }
    }

    @Test(arguments: AIModel.allCases) func requestGoesOnlyToTheKeysOwner(model: AIModel) throws {
        let request = try model.provider.service.request(for: "salam", model: model, key: "secret")
        #expect(request.url?.host() == (model.provider == .claude ? "api.anthropic.com" : "api.openai.com"))
        let body = try #require(request.httpBody.map { String(decoding: $0, as: UTF8.self) })
        #expect(body.contains(model.rawValue) && body.contains("salam") && !body.contains("secret"))
    }

    @Test func keysAreMatchedToTheirCompany() {
        #expect(Provider.claude.accepts("sk-ant-api03-x") && !Provider.claude.accepts("sk-proj-x"))
        #expect(Provider.openAI.accepts("sk-proj-x") && !Provider.openAI.accepts("sk-ant-api03-x"))
        #expect(!Provider.openAI.accepts("hello"))
    }

    @Test(arguments: [AIModel.haiku, .luna]) func realServerRejectsABadKeyCleanly(model: AIModel) async {
        await #expect(throws: ConversionError.keyRejected) { try await AIClient(model: model, key: "not-a-real-key").english(from: "salam") }
    }

    @Test func keysAndModelAreRemembered() throws {
        AppGroup.isDemo = true
        defer { AppGroup.isDemo = false }
        try #require(AppGroup.isDemo, "Stop here rather than touch the real keys")
        for provider in Provider.allCases {
            APIKey.save("test \(provider)", for: provider)
        }
        #expect(APIKey.load(.claude) == "test claude")
        #expect(APIKey.load(.openAI) == "test openAI")
        AIModel.chosen = .luna
        #expect(AIModel.chosen == .luna)
        Provider.allCases.forEach(APIKey.delete)
        #expect(APIKey.load(.claude) == nil && APIKey.load(.openAI) == nil)
    }
}
