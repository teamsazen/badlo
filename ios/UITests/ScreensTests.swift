import XCTest

@MainActor
final class ScreensTests: XCTestCase {
    private let english = "Hey, can't make it tomorrow.\nLet's meet the day after."

    override func setUp() async throws { continueAfterFailure = false }

    private func launch(_ arguments: String...) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments
        app.launch()
        return app
    }

    private func snap(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// A few shots, because the headline on the first screen keeps moving.
    private func snapCalmly(_ name: String) {
        for shot in 1...3 {
            usleep(700_000)
            snap("\(name)\(shot)")
        }
    }

    private func waitUntil(_ seconds: Double, _ condition: () -> Bool) -> Bool {
        let end = Date.now + seconds
        while Date.now < end { if condition() { return true } }
        return condition()
    }

    func testFirstStart() {
        let app = launch("--demo", "--without-key")
        XCTAssert(app.buttons["Save Key"].waitForExistence(timeout: 5))
        sleep(1)
        snap("01-no-key")
    }

    func testChoosesModelAndCompany() {
        let app = launch("--demo")
        XCTAssert(app.buttons["convert"].waitForExistence(timeout: 5))
        sleep(1)
        app.swipeUp()
        let opus = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Opus'")).firstMatch
        opus.tap()
        XCTAssert(waitUntil(2) { opus.isSelected })
        snap("40-claude")
        app.buttons["OpenAI"].tap()
        let field = app.secureTextFields.firstMatch
        XCTAssert(field.waitForExistence(timeout: 3))
        snap("41-openai-key")
        field.tap()
        field.typeText("sk-ant-wrong")
        app.buttons["Save Key"].tap()
        XCTAssert(app.staticTexts["This doesn't look like a key for OpenAI."].waitForExistence(timeout: 3))
        snap("42-wrong-key")
        field.tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 14) + "sk-demo")
        app.buttons["Save Key"].tap()
        let sol = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'GPT-6.2'")).firstMatch
        XCTAssert(sol.waitForExistence(timeout: 3) && sol.isSelected)
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'GPT-6.1'")).firstMatch.tap()
        sleep(1)
        snap("43-openai")
        app.buttons["Remove OpenAI Key"].tap()
        app.buttons["Remove Key"].firstMatch.tap()
        XCTAssert(field.waitForExistence(timeout: 3))
        XCTAssert(app.buttons["convert"].exists, "Falls back to Claude")
        snap("44-removed")
    }

    func testLightAndDark() {
        let device = XCUIDevice.shared, before = device.appearance
        defer { device.appearance = before }
        let app = launch("--demo")
        XCTAssert(app.buttons["convert"].waitForExistence(timeout: 5))
        for (name, appearance) in [("06-light", XCUIDevice.Appearance.light), ("07-dark", .dark)] {
            device.appearance = appearance
            sleep(2)
            snap(name)
        }
    }

    func testTryUndoRedoInTheApp() {
        let app = launch("--demo")
        let field = app.descendants(matching: .any)["try"].firstMatch
        XCTAssert(field.waitForExistence(timeout: 5))
        sleep(1)
        snap("02-home")
        field.tap()
        field.typeText("kal milte hain")
        app.swipeDown()
        app.buttons["Badlo"].firstMatch.tap()
        snap("03-working")
        XCTAssert(waitUntil(5) { field.value as? String == english }, "\(field.value ?? "")")
        app.buttons["Undo"].tap()
        XCTAssert(waitUntil(3) { field.value as? String == "kal milte hain" })
        app.buttons["Redo"].tap()
        XCTAssert(waitUntil(3) { field.value as? String == english })
        snapCalmly("32-home")
        app.swipeUp()
        sleep(1)
        snap("05-bottom")
    }

    /// The real keyboard: Apple's keyboard, the globe, and back. Uses a stand-in for Claude.
    func testGlobeConvertsAndReturns() {
        let app = launch("--demo")
        let field = app.descendants(matching: .any)["try"].firstMatch
        XCTAssert(field.waitForExistence(timeout: 5))
        sleep(1)
        field.tap()
        XCTAssert(app.buttons["Next keyboard"].waitForExistence(timeout: 5))
        usleep(700_000)
        if app.buttons["Back to Typing"].exists { app.buttons["Back to Typing"].tap() } // left open by an earlier run
        XCTAssert(app.keyboards.buttons["shift"].waitForExistence(timeout: 4))
        snap("09-before-typing")
        field.typeText("yar kal nahi aa sakta\nparso milte hain")
        let typed = (field.value as? String ?? "").count
        snapCalmly("30-typing")
        let globe = app.buttons["Next keyboard"]
        chooseBadlo(app, globe)
        usleep(500_000)
        snap("11-keyboard-working")
        let converted = waitUntil(8) { field.value as? String == english }
        snap("12-converted")
        let returned = app.keyboards.keys["k"].waitForExistence(timeout: 4)
        snap("13-returned")
        print("GLOBE converted", converted, "returned", returned, field.value ?? "")
        XCTAssert(converted)

        if returned { chooseBadlo(app, globe) }
        let undo = app.buttons.matching(identifier: "Undo").allElementsBoundByIndex.last!
        XCTAssert(waitUntil(5) { undo.isEnabled && undo.isHittable })
        snap("14-reopened")
        undo.tap()
        XCTAssert(waitUntil(4) { (field.value as? String ?? "").count == typed && (field.value as? String ?? "").hasPrefix("yar") })
        snapCalmly("31-undone")
        app.buttons.matching(identifier: "Redo").allElementsBoundByIndex.last!.tap()
        let redone = waitUntil(4) { field.value as? String == english }
        print("GLOBE redo", redone, (field.value as? String ?? "").debugDescription)
        snap("33-redone")
        XCTAssert(redone)
        print("GLOBE undo and redo ok")
        app.buttons["Back to Typing"].tap()
        XCTAssert(app.keyboards.keys["k"].waitForExistence(timeout: 4), "Back to Typing")
        XCTAssert(returned, "Apple's keyboard must come back by itself")
    }

    private func chooseBadlo(_ app: XCUIApplication, _ globe: XCUIElement) {
        if !globe.waitForExistence(timeout: 3) { snap("10-no-globe"); XCTFail("no globe") }
        var choice: XCUIElement?
        for _ in 0..<3 where choice == nil {
            globe.press(forDuration: 1.2)
            let names = NSPredicate(format: "label BEGINSWITH 'Badlo' OR label BEGINSWITH 'Bolkar'")
            _ = waitUntil(2) {
                choice = app.descendants(matching: .any).matching(names).allElementsBoundByIndex
                    .last { $0.isHittable && $0.frame.minY > app.frame.midY && $0.frame.maxX < app.frame.width * 0.7 && $0.identifier != "convert" }
                return choice != nil
            }
            snap("10-menu")
        }
        print("GLOBE menu item:", choice?.label ?? "not found")
        choice?.tap()
    }
}
