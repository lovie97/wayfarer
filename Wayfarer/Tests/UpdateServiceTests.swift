import XCTest
@testable import Wayfarer

@MainActor final class UpdateServiceTests: XCTestCase {
    private let feed = URL(string: "https://api.github.com/repos/lovie97/wayfarer/releases")!
    private var installed: ReleaseVersion { ReleaseVersion(tag: "v1.2.3-build4")! }
    private func prefs() -> (UserDefaults, String) {
        let name = "app.wayfarer.tests.updates.\(UUID().uuidString)"
        return (UserDefaults(suiteName: name)!, name)
    }
    private func release(_ tag: String, preview: Bool = true, draft: Bool = false) -> [String: Any] {
        let version = ReleaseVersion(tag: tag)?.version.description ?? "1.2.3"
        return ["tag_name": tag, "html_url": "https://github.com/lovie97/wayfarer/releases/tag/\(tag)",
                "draft": draft, "prerelease": preview, "body": "Notes",
                "assets": [["name": "Wayfarer-\(version)-unsigned.ipa", "state": "uploaded",
                            "browser_download_url": "https://github.com/lovie97/wayfarer/releases/download/\(tag)/Wayfarer-\(version)-unsigned.ipa"]]]
    }
    private func response(_ payload: [[String: Any]], status: Int = 200) throws -> (Data, URLResponse) {
        (try JSONSerialization.data(withJSONObject: payload), HTTPURLResponse(url: feed, statusCode: status, httpVersion: nil, headerFields: nil)!)
    }
    func testNumericVersionsAndSameVersionBuildsHaveDeterministicOrder() throws {
        XCTAssertGreaterThan(ReleaseVersion(tag: "v1.2.3-build10")!, installed)
        XCTAssertGreaterThan(ReleaseVersion(tag: "v1.10.0-build1")!, ReleaseVersion(tag: "v1.9.9-build999")!)
        XCTAssertLessThan(ReleaseVersion(tag: "v1.2.3")!, installed)
        for tag in ["v1.2.3-beta.1", "v1.2.3-build0", "v1.2.3-build01", "v1.2.3-build-1", "v1.2.3-build999999999999999999999", "v1.2.3-build5\n", "v1.2.3+build.6", "v1.2.3-build5/path"] {
            XCTAssertNil(ReleaseVersion(tag: tag), tag)
        }
    }
    func testPreviewChannelFindsHighestBuildAndRejectsDraftsAndOtherRepositories() async throws {
        let (preferences, name) = prefs(); defer { preferences.removePersistentDomain(forName: name) }
        var foreign = release("v9.0.0-build1"); foreign["html_url"] = "https://github.com/other/wayfarer/releases/tag/v9.0.0-build1"
        let reply = try response([release("v1.2.3-build5"), release("v1.2.3-build10"), release("v2.0.0-build1", draft: true), foreign])
        let service = UpdateService(preferences: preferences, feedURL: feed, installed: installed, includesPreviews: true, loader: { _ in reply })
        await service.check(manual: true)
        XCTAssertEqual(service.latest?.tag_name, "v1.2.3-build10")
        let url = try XCTUnwrap(service.latest?.sideStoreInstallURL)
        XCTAssertEqual(url.scheme, "sidestore"); XCTAssertEqual(url.host, "install")
        let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
        XCTAssertEqual(query?.count, 1)
        XCTAssertEqual(query?.first?.value, "https://github.com/lovie97/wayfarer/releases/download/v1.2.3-build10/Wayfarer-1.2.3-unsigned.ipa")
    }
    func testStableChannelDoesNotSilentlyOptInToPreviews() async throws {
        let (preferences, name) = prefs(); defer { preferences.removePersistentDomain(forName: name) }
        let reply = try response([release("v8.0.0-build10"), release("v1.3.0", preview: false)])
        let service = UpdateService(preferences: preferences, feedURL: feed, installed: installed, includesPreviews: false, loader: { _ in reply })
        await service.check(manual: true)
        XCTAssertEqual(service.latest?.tag_name, "v1.3.0")
    }
    func testInstallHandoffRejectsMismatchedOrUnuploadedPackages() throws {
        let original = release("v1.2.3-build5")
        for (key, value) in [("browser_download_url", "https://example.com/app.ipa"),
                             ("browser_download_url", "https://github.com/other/wayfarer/releases/download/v1.2.3-build5/Wayfarer-1.2.3-unsigned.ipa"),
                             ("browser_download_url", "https://github.com/lovie97/wayfarer/releases/download/v1.2.3-build5/Wayfarer-1.2.3-unsigned.ipa?redirect=1"),
                             ("name", "different.ipa"), ("state", "starter")] {
            var item = original, assets = item["assets"] as! [[String: String]]
            assets[0][key] = value; item["assets"] = assets
            let parsed = try JSONDecoder().decode(ProductRelease.self, from: JSONSerialization.data(withJSONObject: item))
            XCTAssertNil(parsed.sideStoreInstallURL, value)
        }
    }
    func testAutomaticChecksThrottleAndManualChecksBypassIncludingAfterFailure() async throws {
        let (preferences, name) = prefs(); defer { preferences.removePersistentDomain(forName: name) }
        var calls = 0
        let reply = try response([release("v1.2.3-build5")])
        let service = UpdateService(preferences: preferences, feedURL: feed, installed: installed, includesPreviews: true, loader: { _ in
            calls += 1
            if calls == 1 { throw URLError(.notConnectedToInternet) }
            return reply
        })
        await service.check(); XCTAssertNil(service.latest)
        await service.check(); XCTAssertEqual(calls, 1)
        await service.check(manual: true); XCTAssertEqual(calls, 2); XCTAssertNotNil(service.latest)
    }
    func testDismissalIsBuildSpecificAndManualCheckCanRediscover() async throws {
        let (preferences, name) = prefs(); defer { preferences.removePersistentDomain(forName: name) }
        var date = Date(timeIntervalSince1970: 1_800_000_000), tag = "v1.2.3-build5"
        let service = UpdateService(preferences: preferences, feedURL: feed, installed: installed, includesPreviews: true, now: { date }, loader: { _ in try self.response([self.release(tag)]) })
        await service.check(); service.dismiss(); XCTAssertNil(service.latest)
        date += 86_401; await service.check(); XCTAssertNil(service.latest)
        await service.check(manual: true); XCTAssertEqual(service.latest?.tag_name, tag)
        service.dismiss(); tag = "v1.2.3-build6"; date += 86_401
        await service.check(); XCTAssertEqual(service.latest?.tag_name, tag)
    }
    func testHTTPFailureKeepsKnownUpdateAndNeverClaimsUpToDate() async throws {
        let (preferences, name) = prefs(); defer { preferences.removePersistentDomain(forName: name) }
        var status = 200
        let service = UpdateService(preferences: preferences, feedURL: feed, installed: installed, includesPreviews: true, loader: { _ in try self.response([self.release("v1.2.3-build5")], status: status) })
        await service.check(manual: true); XCTAssertNotNil(service.latest)
        status = 403; await service.check(manual: true)
        XCTAssertNotNil(service.latest)
        XCTAssertEqual(service.message, "Updates could not be checked. Try again when connected to the internet.")
        XCTAssertFalse(service.isChecking)
    }
}
