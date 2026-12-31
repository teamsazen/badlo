import Foundation
import Observation

/// Opening the keyboard converts what is in the field, then hands back to Apple's keyboard.
@MainActor @Observable
final class ConversionModel {
    enum Phase: Equatable {
        case idle, reading, working
        case converted // the field holds the English text: Undo is possible
        case original // the field holds the sender's own text again: Redo is possible
        case failed(String)
    }

    private struct Change {
        var original, result: String
        var isUndone = false
    }

    private(set) var phase = Phase.idle
    var canUndo: Bool { phase == .converted && current != nil }
    var canRedo: Bool { phase == .original && current != nil }

    @ObservationIgnored weak var field: (any EditableField)?
    @ObservationIgnored var finish: () -> Void = {}
    @ObservationIgnored var convert: @Sendable (String) async throws -> String = { message in
        #if DEBUG
        if AppGroup.isDemo {
            try await Task.sleep(for: .milliseconds(900))
            return "Hey, can't make it tomorrow.\nLet's meet the day after."
        }
        #endif
        let model = AIModel.chosen
        guard let key = APIKey.load(model.provider) else { throw ConversionError.noKey }
        return try await AIClient(model: model, key: key).english(from: message)
    }
    @ObservationIgnored private var task: Task<Void, Never>?
    private var current: Int?

    /// The last few changes, for Undo and Redo. Only in memory, so messages are never written to disk.
    private static var history: [Change] = []
    static func forget() { history = [] }

    /// While the keyboard slides in, before its text field can be read.
    func keyboardWillOpen() { phase = .reading }
    func keyboardOpened() { run(isOpening: true) }
    func convertNow() { run(isOpening: false) }

    func cancel() {
        task?.cancel()
        phase = .idle
    }

    func undo() { swap(isUndo: true) }
    func redo() { swap(isUndo: false) }

    /// For tests: waits for the current work.
    func wait() async { await task?.value }

    private func swap(isUndo: Bool) {
        guard isUndo ? canUndo : canRedo, let field, let current, Self.history.indices.contains(current) else { return }
        let change = Self.history[current]
        task = Task {
            do {
                try await field.replaceAll(isUndo ? change.result : change.original, with: isUndo ? change.original : change.result)
                Self.history[current].isUndone = isUndo
                phase = isUndo ? .original : .converted
            } catch { fail(error) }
        }
    }

    private func run(isOpening: Bool) {
        task?.cancel()
        guard let field else { return }
        phase = .reading
        task = Task {
            do {
                try await Task.sleep(for: .milliseconds(120)) // iOS fills in the text context shortly after opening
                let selection = field.selection
                let text = selection.isEmpty ? try await field.readAll() : selection
                try Task.checkCancellation()
                guard text.contains(where: \.isLetter) else { return phase = .idle }

                if isOpening, selection.isEmpty {
                    if let index = Self.history.lastIndex(where: { $0.result == text }) {
                        return show(index, .converted)
                    }
                    if let index = Self.history.lastIndex(where: { $0.original == text && $0.isUndone }) {
                        return show(index, .original)
                    }
                }

                phase = .working
                let result = try await convert(text)
                try Task.checkCancellation()
                if selection.isEmpty {
                    try await field.replaceAll(text, with: result)
                    Self.history = (Self.history + [Change(original: text, result: result)]).suffix(20)
                    show(Self.history.count - 1, .converted)
                } else {
                    guard field.selection == selection else { throw ConversionError.textChanged }
                    field.insert(result) // replaces the selection
                    current = nil
                    phase = .converted
                }
                finish()
            } catch { fail(error) }
        }
    }

    private func show(_ index: Int, _ phase: Phase) {
        current = index
        self.phase = phase
    }

    private func fail(_ error: any Error) {
        guard !(error is CancellationError), (error as? URLError)?.code != .cancelled else { return }
        phase = .failed(error.localizedDescription)
    }
}
