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

    private func priceRow(_ app: XCUIApplication) -> XCUIElement {
        app.buttons.containing(NSPredicate(format: "label CONTAINS '$' AND label CONTAINS 'FDA-approved'")).firstMatch
    }

    func testCompareFilterAndOpen() {
        let app = open()
        XCTAssertTrue(app.navigationBars["ED med prices"].waitForExistence(timeout: 20))
        app.buttons["Tadalafil"].firstMatch.tap()
        app.buttons["Lowest price"].firstMatch.tap()
        app.buttons["Filter"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Your search"].waitForExistence(timeout: 10))
        app.buttons.containing(NSPredicate(format: "label CONTAINS 'Your state'")).firstMatch.tap()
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
        XCTAssertTrue(safari.wait(for: .runningForeground, timeout: 20))
        sleep(10)
        keep("14-safari")
    }

    func testCombinations() {
        let app = open(["-medicine", "combination"])
        XCTAssertTrue(app.navigationBars["ED med prices"].waitForExistence(timeout: 20))
        app.buttons.containing(NSPredicate(format: "label CONTAINS 'sellers' AND label CONTAINS 'from $'")).firstMatch.tap()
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
        XCTAssertTrue(app.buttons.containing(NSPredicate(format: "label CONTAINS 'Refill due'")).firstMatch.waitForExistence(timeout: 10))
        keep("33-reminded")
    }
}
