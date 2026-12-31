/// The part of iOS's text document proxy the converter needs. Contexts can be partial: iOS often shows only the current line.
@MainActor
protocol EditableField: AnyObject {
    var before: String { get }
    var after: String { get }
    var selection: String { get }
    func moveCursor(by characters: Int)
    func insert(_ text: String)
    func deleteBackward()
}

extension EditableField {
    /// Reads the whole field by walking the cursor back through it, then returns the cursor to the end.
    func readAll() async throws -> String {
        try await moveToEnd()
        var text = before
        guard !text.isEmpty else { return "" }
        guard try await settle(after: { moveCursor(by: -text.count) }) else { return text } // cursor moves are blocked
        for _ in 0..<200 {
            let part = before
            if part.isEmpty {
                let crossed = try await crossLines(by: -1)
                guard crossed > 0 else { break }
                text = String(repeating: "\n", count: crossed) + text
            } else {
                text = part + text
                try await settle { moveCursor(by: -part.count) }
            }
        }
        try await moveToEnd()
        return text
    }

    /// Replaces `old`, which must be everything before the cursor. Checks first, so other text is never deleted.
    func replaceAll(_ old: String, with new: String) async throws {
        if !endsWith(old) {
            // After a pause iOS can report old or no text. Moving the cursor there and back refreshes it.
            try await settle { moveCursor(by: -1) }
            try await settle { moveCursor(by: 1) }
        }
        guard endsWith(old) else { throw ConversionError.textChanged }
        try await settle { for _ in old { deleteBackward() } }
        for _ in 0..<5 {
            // Let slow apps catch up before deciding that something is left over.
            try await Task.sleep(for: .milliseconds(40))
            let rest = before
            guard !rest.isEmpty, old.hasPrefix(rest) else { break }
            try await settle { for _ in rest { deleteBackward() } }
        }
        insert(new)
    }

    private func endsWith(_ text: String) -> Bool {
        !before.isEmpty && text.hasSuffix(before) && after.isEmpty
    }

    private func moveToEnd() async throws {
        // Repetitive text can look the same after a move, so give up only after several moves without a change.
        var unchanged = 0
        for _ in 0..<200 where unchanged < 8 {
            let rest = after
            if rest.isEmpty {
                guard try await crossLines(by: 1) > 0 else { return }
            } else {
                unchanged = try await settle { moveCursor(by: rest.count) } ? 0 : unchanged + 1
            }
        }
    }

    /// At the edge of a line iOS shows nothing beyond it, so step over it and look. Returns the line breaks crossed,
    /// or 0 at the edge of the field. Only blank lines look identical to each other, so only they need several steps.
    private func crossLines(by step: Int) async throws -> Int {
        let steps = before.isEmpty && after.isEmpty ? 4 : 1
        for count in 1...steps where try await settle(after: { moveCursor(by: step) }) { return count }
        return 0
    }

    /// Edits reach the other app asynchronously. Waits until the visible text changes; false if it does not.
    @discardableResult
    private func settle(after edit: () -> Void) async throws -> Bool {
        let old = (before, after)
        edit()
        for _ in 0..<8 {
            try await Task.sleep(for: .milliseconds(20))
            if (before, after) != old { return true }
        }
        return false
    }
}
