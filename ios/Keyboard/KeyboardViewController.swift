import SwiftUI
import UIKit

final class KeyboardViewController: UIInputViewController {
    private let conversion = ConversionModel()
    private var host: UIHostingController<KeyboardView>?
    private var isOpen = false

    override func viewDidLoad() {
        super.viewDidLoad()
        conversion.field = self
        conversion.finish = { [weak self] in self?.returnToTyping() }

        let host = UIHostingController(rootView: rootView)
        self.host = host
        host.view.backgroundColor = .clear
        host.view.translatesAutoresizingMaskIntoConstraints = false
        addChild(host)
        view.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        host.didMove(toParent: self)
    }

    private var rootView: KeyboardView {
        KeyboardView(model: conversion, hasFullAccess: hasFullAccess) { [weak self] in self?.advanceToNextInputMode() }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        host?.rootView = rootView
        if hasFullAccess, !isOpen { conversion.keyboardWillOpen() }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        trace("didAppear open=\(isOpen) window=\(view.window != nil)")
        guard hasFullAccess, !isOpen else { return } // iOS can report the same opening twice
        isOpen = true
        AppGroup.keyboardWorks = true
        conversion.keyboardOpened()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        trace("willDisappear")
        conversion.cancel()
        isOpen = false
    }

    /// Lets the result be seen for a moment, then brings Apple's keyboard back.
    private func returnToTyping() {
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(450))
            guard let self, isOpen else { return }
            trace("advance")
            advanceToNextInputMode()
        }
    }

    private func trace(_ event: String) {
        #if DEBUG
        AppGroup.trace("\(ObjectIdentifier(self).hashValue % 1000) \(event)")
        #endif
    }
}

extension KeyboardViewController: EditableField {
    var before: String { textDocumentProxy.documentContextBeforeInput ?? "" }
    var after: String { textDocumentProxy.documentContextAfterInput ?? "" }
    var selection: String { textDocumentProxy.selectedText ?? "" }
    func moveCursor(by characters: Int) { textDocumentProxy.adjustTextPosition(byCharacterOffset: characters) }
    func insert(_ text: String) { textDocumentProxy.insertText(text) }
    func deleteBackward() { textDocumentProxy.deleteBackward() }
}
