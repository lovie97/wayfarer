import XCTest

final class WayfarerUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    @MainActor
    func testPublishedUpdateHasSideStoreHandoffAndGuideFallback() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--skip-onboarding", "--preview-update"]
        app.launch()
        XCTAssertTrue(app.buttons["update.install"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["update.install"].isEnabled)
        XCTAssertTrue(app.buttons["Open Update Guide"].exists)
        app.buttons["update.install"].tap()
        XCTAssertTrue(app.staticTexts["SideStore could not be opened. Use the update guide instead."].waitForExistence(timeout: 5))
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Wayfarer in-app update handoff"
        screenshot.lifetime = .keepAlways; add(screenshot)
        app.buttons["Not Now"].tap()
        XCTAssertTrue(app.buttons["Movement"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testUpdateInstallationIsBlockedDuringActiveRoute() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--skip-onboarding", "--preview-update", "--preview-active-route"]
        app.launch()
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons["update.install"].exists)
        app.buttons["Settings"].tap()
        app.swipeUp()
        let updates = app.buttons["Updates"]
        if !updates.exists { app.swipeUp() }
        XCTAssertTrue(updates.waitForExistence(timeout: 5)); updates.tap()
        XCTAssertTrue(app.buttons["update.install"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["update.install"].isEnabled)
        XCTAssertTrue(app.staticTexts["Stop & Restore before installing an update."].exists)
    }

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
        app.buttons["Movement"].tap()
        app.buttons["Draw Route"].tap()
        XCTAssertTrue(app.buttons["Driving"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Cycling"].exists)
        app.buttons["Cycling"].tap()
        XCTAssertTrue(app.buttons["Freehand"].waitForExistence(timeout: 5))
        let roads = app.switches["Follow roads"]
        XCTAssertTrue(roads.exists)
        roads.tap()
        XCTAssertEqual(roads.value as? String, "0")
        let map = app.maps.allElementsBoundByIndex.last!
        XCTAssertTrue(map.exists)
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: 0.43)).tap()
        XCTAssertTrue(app.staticTexts["1 point"].waitForExistence(timeout: 5))
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.55, dy: 0.50)).tap()
        let use = app.buttons["Use Route"]
        expectation(for: NSPredicate(format: "enabled == true"), evaluatedWith: use)
        waitForExpectations(timeout: 5)
        // Select the marker before holding its glyph to drag.
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: 0.405)).tap()
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: 0.405)).press(forDuration: 1, thenDragTo: map.coordinate(withNormalizedOffset: CGVector(dx: 0.42, dy: 0.56)))
        app.buttons["Undo"].tap()
        XCTAssertTrue(use.isEnabled, "Undoing a point edit must keep both waypoints")
        capture("Route editor with waypoint history")
        app.buttons["Undo"].tap()
        XCTAssertFalse(use.isEnabled)
        app.buttons["Redo"].tap()
        XCTAssertTrue(use.isEnabled)
        use.tap()
        XCTAssertTrue(app.staticTexts["Route Preview"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Start Cycling"].exists)
        XCTAssertFalse(app.buttons["Start Cycling"].isEnabled)
        XCTAssertTrue(app.sliders["Route speed"].exists)
        app.sliders["Route speed"].adjust(toNormalizedSliderPosition: 0.7)
        app.buttons["Save Route"].tap()
        let name = app.alerts.textFields["Route name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        let existing = name.value as? String ?? ""
        name.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: existing.count) + "QA cycling route")
        app.alerts.buttons["Save"].tap()
        app.buttons["Close route"].tap()
        app.buttons["Favourites and history"].tap()
        app.buttons["Saved Routes"].tap()
        let saved = app.buttons.matching(NSPredicate(format: "label CONTAINS 'QA cycling route'")).firstMatch
        XCTAssertTrue(saved.waitForExistence(timeout: 5))
        saved.tap()
        XCTAssertTrue(app.buttons["Start Cycling"].waitForExistence(timeout: 5))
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
        XCTAssertTrue(app.buttons["Set Location"].waitForExistence(timeout: 30))
        XCTAssertFalse(app.buttons["Set Location"].isEnabled)
        XCTAssertTrue(app.buttons["Add to favourites"].exists)
        XCTAssertFalse(app.buttons["Driving"].exists)
        app.buttons["Collapse location details"].tap()
        XCTAssertFalse(app.buttons["Plan Route"].exists)
        XCTAssertTrue(app.buttons["Set Location"].exists)
        app.buttons["Expand location details"].tap()
        app.buttons["Plan Route"].tap()
        XCTAssertTrue(app.buttons["Driving"].exists)
        XCTAssertFalse(app.buttons["Set Location"].exists)
    }

    @MainActor
    func testActiveRouteSpeedAndPersistentRestoreControls() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--skip-onboarding", "--preview-active-route"]
        app.launch()
        let follow = app.buttons["map.follow"]
        XCTAssertTrue(follow.waitForExistence(timeout: 15))
        app.buttons["Collapse route details"].tap()
        follow.tap()
        XCTAssertEqual(follow.value as? String, "Following")
        app.maps.firstMatch.pinch(withScale: 1.8, velocity: 1)
        XCTAssertEqual(follow.value as? String, "Free map")
        follow.tap()
        app.buttons["Zoom out"].tap()
        XCTAssertEqual(follow.value as? String, "Free map")
        app.buttons["Expand route details"].tap()
        let speed = app.sliders["Route speed"]
        XCTAssertTrue(speed.waitForExistence(timeout: 15))
        XCTAssertTrue(speed.isEnabled)
        app.buttons["Pause"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Resume"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(speed.isEnabled)
        speed.adjust(toNormalizedSliderPosition: 1)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Maximum '")).firstMatch.exists)
        app.buttons["Collapse route details"].tap()
        XCTAssertTrue(app.buttons["Stop & Restore"].firstMatch.isHittable)
        app.buttons["Expand route details"].tap()
        XCTAssertTrue(speed.isEnabled)
        app.buttons["Resume"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Pause"].firstMatch.waitForExistence(timeout: 5))
    }

    @MainActor
    func testFreehandCanUndoRedoAndMoveMap() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--skip-onboarding"]
        app.launch()
        XCTAssertTrue(app.buttons["Movement"].waitForExistence(timeout: 15))
        app.buttons["Movement"].tap(); app.buttons["Draw Route"].tap()
        XCTAssertTrue(app.buttons["Freehand"].waitForExistence(timeout: 5))
        app.buttons["Freehand"].tap()
        app.switches["Follow roads"].tap()
        let map = app.maps.allElementsBoundByIndex.last!
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.45)).press(forDuration: 0.1, thenDragTo: map.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.55)))
        let use = app.buttons["Use Route"]
        expectation(for: NSPredicate(format: "enabled == true"), evaluatedWith: use)
        waitForExpectations(timeout: 5)
        app.buttons["Undo"].tap(); XCTAssertFalse(use.isEnabled)
        app.buttons["Redo"].tap(); XCTAssertTrue(use.isEnabled)
        app.buttons["Move map"].tap()
        XCTAssertTrue(app.buttons["Draw"].waitForExistence(timeout: 5))
        let zoom = app.buttons.matching(identifier: "Zoom out")
        zoom.element(boundBy: zoom.count - 1).tap()
        app.buttons["Draw"].tap()
        XCTAssertTrue(use.isEnabled)
    }

    @MainActor
    func testJoystickLeavesMapVisibleAndHasSideAndSpeedOptions() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--skip-onboarding", "--preview-joystick"]
        app.launch()
        let pad = app.otherElements["Movement joystick"]
        XCTAssertTrue(app.buttons["Joystick options"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["Stop & Restore"].firstMatch.isHittable)
        XCTAssertFalse(app.textFields["Search places or coordinates"].exists)
        XCTAssertTrue(app.maps.firstMatch.exists)
        capture("Compact joystick over the map")
        app.buttons["Joystick options"].tap()
        XCTAssertTrue(app.switches["Joystick on left"].waitForExistence(timeout: 5))
        app.switches["Joystick on left"].tap()
        XCTAssertTrue(app.sliders["Maximum speed"].exists)
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Hold position and close joystick"].isHittable)
    }

    @MainActor
    func testVPNConnectActionExplainsMissingCompanionInSimulator() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--skip-onboarding"]
        app.launch()
        XCTAssertTrue(app.buttons["Connect VPN"].waitForExistence(timeout: 15))
        app.buttons["Connect VPN"].tap()
        XCTAssertTrue(app.staticTexts["Install LocalDevVPN, then tap Connect VPN."].waitForExistence(timeout: 5))
    }

#if ROAD_SMOKE
    @MainActor
    func testLiveRoadPlanningSmoke() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--skip-onboarding"]
        app.launch()
        let search = app.textFields["Search places or coordinates"]
        XCTAssertTrue(search.waitForExistence(timeout: 15))
        search.tap(); search.typeText("51.5074, -0.1278\n")
        XCTAssertTrue(app.buttons["Set Location"].waitForExistence(timeout: 20))
        app.buttons["Movement"].tap(); app.buttons["Draw Route"].tap()
        XCTAssertTrue(app.switches["Follow roads"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.switches["Follow roads"].value as? String, "1")
        let map = app.maps.allElementsBoundByIndex.last!
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.53)).tap()
        let use = app.buttons["Use Route"]
        expectation(for: NSPredicate(format: "enabled == true"), evaluatedWith: use)
        waitForExpectations(timeout: 5)
        use.tap()
        XCTAssertTrue(app.staticTexts["Route Preview"].waitForExistence(timeout: 45))
        XCTAssertTrue(app.buttons["Start Walking"].exists)
        capture("Live road route preview")
    }
#endif

    @MainActor
    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIApplication().screenshot())
        attachment.name = name; attachment.lifetime = .keepAlways; add(attachment)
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
