import XCTest

final class WayfarerUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    @MainActor
    func testIntroductionAndSetupAreReachable() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--reset-onboarding"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Welcome to Wayfarer"].waitForExistence(timeout: 15))
        let next = app.buttons["onboarding.next"]
        for page in 2...4 {
            expectation(for: NSPredicate(format: "enabled == true"), evaluatedWith: next)
            waitForExpectations(timeout: 5)
            next.tap()
            expectation(for: NSPredicate(format: "value == %@", String(page)), evaluatedWith: next)
            waitForExpectations(timeout: 5)
        }
        XCTAssertTrue(app.buttons["Set Up This iPhone"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.switches["Share Anonymous Usage Statistics"].exists)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Wayfarer onboarding"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    @MainActor
    func testSettingsAndLanguageSelection() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--show-settings"]
        app.launch()
        addUIInterruptionMonitor(withDescription: "Location permission") { alert in
            if alert.buttons["Allow While Using App"].exists { alert.buttons["Allow While Using App"].tap(); return true }
            return false
        }
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 15))
        let language = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Language'")).firstMatch
        XCTAssertTrue(language.waitForExistence(timeout: 5))
        language.tap()
        XCTAssertTrue(app.navigationBars["Language"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS 'English'")).firstMatch.exists)
        let spanish = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Español'")).firstMatch
        if !spanish.isHittable { app.swipeUp() }
        spanish.tap()
        XCTAssertTrue(app.navigationBars["Idioma"].waitForExistence(timeout: 5))
        app.swipeDown()
        let arabic = app.buttons.matching(NSPredicate(format: "label CONTAINS 'العربية'")).firstMatch
        arabic.tap()
        XCTAssertTrue(app.navigationBars["اللغة"].waitForExistence(timeout: 5))
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Wayfarer language selection"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    @MainActor
    func testManualRouteAndModeControls() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--skip-onboarding"]
        app.launch()
        XCTAssertTrue(app.buttons["Movement"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["Driving"].exists)
        XCTAssertTrue(app.buttons["Cycling"].exists)
        app.buttons["Cycling"].tap()
        app.buttons["Movement"].tap()
        app.buttons["Draw Route"].tap()
        XCTAssertTrue(app.buttons["Freehand"].waitForExistence(timeout: 5))
        let map = app.maps.firstMatch
        XCTAssertTrue(map.exists)
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: 0.43)).tap()
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.55, dy: 0.50)).tap()
        let use = app.buttons["Use Route"]
        expectation(for: NSPredicate(format: "enabled == true"), evaluatedWith: use)
        waitForExpectations(timeout: 5)
        use.tap()
        XCTAssertTrue(app.staticTexts["Route Preview"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Start Cycling"].exists)
        XCTAssertFalse(app.buttons["Start Cycling"].isEnabled)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Wayfarer manual cycling route"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    @MainActor
    func testCoordinateSearchSelectsTargetWithoutPairing() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--skip-onboarding"]
        app.launch()
        let search = app.textFields["Search places or coordinates"]
        XCTAssertTrue(search.waitForExistence(timeout: 15))
        search.tap()
        search.typeText("51.50740, -0.12780\n")
        XCTAssertTrue(app.buttons["Start Location"].waitForExistence(timeout: 30))
        XCTAssertFalse(app.buttons["Start Location"].isEnabled)
        XCTAssertTrue(app.buttons["Add to favourites"].exists)
    }

    @MainActor
    func testLargeTextMapControlsRemainReachable() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--skip-onboarding",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["Settings"].isHittable)
        XCTAssertTrue(app.maps.firstMatch.exists)
        let movement = app.buttons["Movement"]
        for _ in 0..<4 where !movement.isHittable {
            app.scrollViews.firstMatch.swipeUp()
        }
        XCTAssertTrue(movement.isHittable)
        movement.tap()
        XCTAssertTrue(app.buttons["Draw Route"].waitForExistence(timeout: 5))
        app.buttons["Draw Route"].tap()
        let cancel = app.buttons["Cancel"]
        for _ in 0..<4 where !cancel.isHittable {
            app.scrollViews.firstMatch.swipeUp()
        }
        XCTAssertTrue(cancel.isHittable)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Wayfarer accessibility text size"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        cancel.tap()
    }
}
