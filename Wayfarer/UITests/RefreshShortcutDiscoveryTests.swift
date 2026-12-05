#if INTENT_SMOKE
import XCTest

/// Optional integration check against Apple's Shortcuts app on the isolated QA simulator.
/// This checks discovery/insertion, not lock-screen authentication or SideStore refresh.
final class RefreshShortcutDiscoveryTests: XCTestCase {
    @MainActor func testUnlockActionInShortcuts() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--skip-onboarding"]
        app.launch()
        XCTAssertTrue(app.buttons["Movement"].waitForExistence(timeout: 15))
        let shortcuts = XCUIApplication(bundleIdentifier: "com.apple.shortcuts")
        shortcuts.launch()
        XCTAssertTrue(shortcuts.wait(for: .runningForeground, timeout: 15))
        // The system replaces the initial SF Symbol label after accessibility loads.
        let create = shortcuts.buttons.matching(NSPredicate(format: "label IN %@", ["add", "Create Shortcut"])).firstMatch
        if !create.exists, shortcuts.buttons["BackButton"].firstMatch.exists {
            shortcuts.buttons["BackButton"].firstMatch.tap()
        }
        XCTAssertTrue(create.waitForExistence(timeout: 10))
        create.tap()
        let search = shortcuts.searchFields["Search Actions"]
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        search.typeText("Unlock to Refresh Apps")
        let action = shortcuts.cells.containing(.staticText, identifier: "Unlock to Refresh Apps").firstMatch
        XCTAssertTrue(action.waitForExistence(timeout: 20))
        action.tap()
        XCTAssertTrue(shortcuts.otherElements.matching(NSPredicate(format: "label == %@", "Unlock to Refresh Apps")).firstMatch.waitForExistence(timeout: 5))
        let screenshot = XCTAttachment(screenshot: shortcuts.screenshot())
        screenshot.name = "Wayfarer unlock action inserted in Shortcuts"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        // Remove only the action just inserted into this new test shortcut.
        shortcuts.buttons["Remove Action"].firstMatch.tap()
        shortcuts.buttons["BackButton"].firstMatch.tap()
    }
}
#endif
