import XCTest

/// Taps through what a reader does: compare, filter, open a price and its page, add up a month, save it with a refill date.
final class WalkTests: XCTestCase {
    private func open(_ arguments: [String] = []) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = arguments
        app.launch()
        return app
    }

    private func keep(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// A list row by its words, whether the row carries them itself or in the texts inside it.
    private func row(_ app: XCUIApplication, _ words: String) -> XCUIElement {
        let says = NSPredicate(format: words)
        let own = app.buttons.matching(says).firstMatch
        return own.waitForExistence(timeout: 5) ? own : app.buttons.containing(says).firstMatch
    }

    private func priceRow(_ app: XCUIApplication) -> XCUIElement { row(app, "label CONTAINS '$' AND label CONTAINS 'FDA-approved'") }

    func testCompareFilterAndOpen() {
        let app = open()
        XCTAssertTrue(app.navigationBars["ED med prices"].waitForExistence(timeout: 20))
        app.buttons["Tadalafil"].firstMatch.tap()
        app.buttons["Lowest price"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label ==[c] 'Prescription included'")).firstMatch.waitForExistence(timeout: 5))
        app.buttons["Filter"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Your search"].waitForExistence(timeout: 10))
        row(app, "label CONTAINS 'Your state'").tap()
        let state = app.buttons["Colorado"].firstMatch
        XCTAssertTrue(state.waitForExistence(timeout: 10))
        keep("10-states")
        state.tap()
        app.switches.firstMatch.switches.firstMatch.tap()
        app.buttons["I need one"].firstMatch.tap()
        keep("11-filter")
        app.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Colorado, FDA-approved only, prescription included"].waitForExistence(timeout: 10))
        keep("12-filtered")
        priceRow(app).tap()
        let go = app.buttons["See this price"].firstMatch
        XCTAssertTrue(go.waitForExistence(timeout: 10))
        keep("13-offer")
        go.tap()
        let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        XCTAssertTrue(safari.wait(for: .runningForeground, timeout: 90))
        sleep(10)
        keep("14-safari")
    }

    func testCombinations() {
        let app = open(["-medicine", "combination"])
        XCTAssertTrue(app.navigationBars["ED med prices"].waitForExistence(timeout: 20))
        row(app, "label CONTAINS 'sellers' AND label CONTAINS 'from $'").tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS[c] 'lowest price first'")).firstMatch.waitForExistence(timeout: 10))
        keep("20-one-ingredient-list")
    }

    func testCostSaveAndRefill() {
        let app = open(["-tab", "cost"])
        XCTAssertTrue(app.navigationBars["Monthly cost"].waitForExistence(timeout: 20))
        app.buttons["Increment"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["9 doses a month"].waitForExistence(timeout: 5))
        keep("30-cost")
        priceRow(app).tap()
        XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: 10))
        app.buttons["Save"].tap()
        app.tabBars.buttons["Saved"].tap()
        let remind = app.buttons["Add a refill reminder"].firstMatch
        XCTAssertTrue(remind.waitForExistence(timeout: 10))
        keep("31-saved")
        remind.tap()
        XCTAssertTrue(app.navigationBars["Refill reminder"].waitForExistence(timeout: 10))
        keep("32-refill")
        app.navigationBars["Refill reminder"].buttons["Save"].tap()
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"]
        if allow.waitForExistence(timeout: 8) { allow.tap() }
        XCTAssertTrue(row(app, "label CONTAINS 'Refill due'").waitForExistence(timeout: 10))
        keep("33-reminded")
        row(app, "label CONTAINS 'Same price as when you saved it'").swipeLeft()
        let remove = app.buttons["Remove"].firstMatch
        XCTAssertTrue(remove.waitForExistence(timeout: 5))
        keep("34-remove")
        remove.tap()
        XCTAssertTrue(app.staticTexts["Save a price to follow it"].waitForExistence(timeout: 10))
    }
}
