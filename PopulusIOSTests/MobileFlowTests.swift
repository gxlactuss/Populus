import XCTest

final class MobileFlowTests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    @MainActor
    private func launch(tutorial: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-seenTutorial", tutorial ? "NO" : "YES", "-musicOn", "NO", "-mapStyle", "day"]
        app.launch()
        XCTAssertTrue(app.buttons["Rectangle"].waitForExistence(timeout: 25))
        XCTAssertTrue(app.staticTexts["Getting the planet ready…"].waitForNonExistence(timeout: 25))
        return app
    }

    @MainActor
    private func point(_ app: XCUIApplication, _ x: Double, _ y: Double) -> XCUICoordinate {
        app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y))
    }

    @MainActor
    func testDrawingUndoGuessHistoryAndSettings() {
        let app = launch()
        let guess = app.buttons["Guess"]
        XCTAssertFalse(guess.isEnabled)
        for tool in ["Freehand", "Circle", "Ellipse", "Rectangle"] {
            app.buttons[tool].tap()
            point(app, 0.35, 0.4).press(forDuration: 0.05, thenDragTo: point(app, 0.65, 0.58))
            if tool != "Freehand" { XCTAssertTrue(guess.isEnabled, tool) }
        }
        app.buttons["Clear"].tap()
        XCTAssertFalse(guess.isEnabled)
        app.buttons["Undo"].tap()
        XCTAssertTrue(guess.isEnabled)
        guess.tap()
        XCTAssertTrue(app.buttons["View map"].waitForExistence(timeout: 20))
        attach(app, "Population result")
        let share = app.buttons["Share result"]
        XCTAssertTrue(share.waitForExistence(timeout: 20))
        XCTAssertTrue(app.staticTexts["Peak density"].waitForExistence(timeout: 5))
        app.scrollViews.firstMatch.swipeUp()
        for _ in 0..<3 {
            if share.isHittable { break }
            app.scrollViews.firstMatch.swipeUp()
        }
        var lastFrame = CGRect.null
        var stableReads = 0
        let settled = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            let frame = share.frame
            stableReads = frame == lastFrame ? stableReads + 1 : 0
            lastFrame = frame
            return share.isHittable && stableReads >= 2
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [settled], timeout: 10), .completed, app.debugDescription)
        share.tap()
        let copy = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Copy")).firstMatch
        attach(app, "Share sheet")
        XCTAssertTrue(copy.waitForExistence(timeout: 10), app.debugDescription)
        copy.tap()
        app.buttons["View map"].tap()
        app.buttons["Heatmap"].tap()
        XCTAssertTrue(app.staticTexts["PEOPLE PER KM²"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Result"].exists)
        attach(app, "Population heatmap")
        app.buttons["Map menu"].tap()
        app.buttons["Switch to night"].tap()
        XCTAssertTrue(app.buttons["Result"].exists)
        attach(app, "Night map")
        app.buttons["Map menu"].tap()
        XCTAssertTrue(app.buttons["Switch to day"].exists)
        app.buttons["History"].tap()
        XCTAssertTrue(app.navigationBars["History"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["High scores"].exists)
        app.buttons["Done"].tap()
        app.buttons["Map menu"].tap()
        app.buttons["Settings"].tap()
        XCTAssertTrue(app.switches["Music"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.switches["Sound Effects"].exists)
        app.buttons["Done"].tap()
        app.buttons["Next round"].tap()
        XCTAssertTrue(app.buttons["Rectangle"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Guess"].isEnabled)
        attach(app, "Phone gameplay")
    }

    @MainActor
    func testTutorial() {
        let app = launch(tutorial: true)
        XCTAssertTrue(app.buttons["Skip"].waitForExistence(timeout: 25))
        app.buttons["Next"].tap()
        app.buttons["Next"].tap()
        app.buttons["Start playing"].tap()
        XCTAssertTrue(app.buttons["Rectangle"].isHittable)
    }

    @MainActor
    func testPolygonAndLandscape() {
        let app = launch()
        app.buttons["Polygon"].tap()
        point(app, 0.3, 0.4).tap()
        point(app, 0.7, 0.4).tap()
        point(app, 0.6, 0.6).tap()
        XCTAssertFalse(app.buttons["Guess"].isEnabled)
        point(app, 0.3, 0.4).tap()
        attach(app, "Closed polygon")
        XCTAssertTrue(app.buttons["Guess"].isEnabled)
        app.buttons["Pan"].tap()
        point(app, 0.5, 0.45).press(forDuration: 0.05, thenDragTo: point(app, 0.6, 0.5))
        XCTAssertTrue(app.buttons["Guess"].isEnabled)
        XCUIDevice.shared.orientation = .landscapeLeft
        if app.frame.width < 600 {
            let landscape = XCTNSPredicateExpectation(predicate: NSPredicate(format: "frame.size.width > frame.size.height"), object: app)
            XCTAssertEqual(XCTWaiter.wait(for: [landscape], timeout: 5), .completed)
        }
        app.buttons["Rectangle"].tap()
        XCTAssertTrue(app.buttons["Guess"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Guess"].isHittable)
        XCTAssertTrue(app.buttons["Map menu"].isHittable)
        attach(app, "Landscape gameplay")
        XCUIDevice.shared.orientation = .portrait
    }

    @MainActor
    private func attach(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
