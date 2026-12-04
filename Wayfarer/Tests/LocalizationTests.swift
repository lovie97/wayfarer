import XCTest
@testable import Wayfarer

final class LocalizationTests: XCTestCase {
    func testPointCountUsesBundledPluralRules() {
        XCTAssertEqual(L10n.pointCount(0, language: .english), "0 points")
        XCTAssertEqual(L10n.pointCount(1, language: .english), "1 point")
        XCTAssertEqual(L10n.pointCount(2, language: .english), "2 points")
        XCTAssertEqual(L10n.pointCount(0, language: .french), "0 point")
        XCTAssertEqual(L10n.pointCount(1, language: .french), "1 point")
        XCTAssertEqual(L10n.pointCount(2, language: .french), "2 points")
        XCTAssertEqual(L10n.pointCount(1, language: .german), "1 Punkt")
        XCTAssertEqual(L10n.pointCount(2, language: .german), "2 Punkte")
        XCTAssertEqual(L10n.pointCount(1, language: .spanish), "1 punto")
        XCTAssertEqual(L10n.pointCount(2, language: .spanish), "2 puntos")
        XCTAssertEqual(L10n.pointCount(1, language: .hebrew), "נקודה אחת")
        XCTAssertEqual(L10n.pointCount(2, language: .hebrew), "שתי נקודות")
        XCTAssertEqual(L10n.pointCount(3, language: .hebrew), "3 נקודות")
        XCTAssertEqual(L10n.pointCount(2, language: .simplifiedChinese), "2 个点")
        XCTAssertEqual(L10n.pointCount(2, language: .traditionalChinese), "2 個點")
        XCTAssertEqual(L10n.pointCount(2, language: .japanese), "2 地点")
        XCTAssertEqual(L10n.pointCount(2, language: .vietnamese), "2 điểm")
    }

    func testArabicPointCountCoversAllSixPluralCategories() {
        XCTAssertEqual(L10n.pointCount(0, language: .arabic), "لا نقاط")
        XCTAssertEqual(L10n.pointCount(1, language: .arabic), "نقطة واحدة")
        XCTAssertEqual(L10n.pointCount(2, language: .arabic), "نقطتان")
        for (count, noun) in [(3, "نقاط"), (10, "نقاط"), (11, "نقطة"), (99, "نقطة"), (100, "نقطة"), (103, "نقاط"), (111, "نقطة")] {
            let number = count.formatted(.number.locale(AppLanguage.arabic.locale))
            XCTAssertEqual(L10n.pointCount(count, language: .arabic), "\(number) \(noun)")
        }
    }

    func testPointCountFormatsNumbersInTheSelectedLanguage() {
        let english = L10n.pointCount(1234, language: .english)
        let german = L10n.pointCount(1234, language: .german)
        let french = L10n.pointCount(1234, language: .french)
        XCTAssertEqual(english, "1,234 points")
        XCTAssertEqual(german, "1.234 Punkte")
        XCTAssertTrue(french.hasPrefix(1234.formatted(.number.locale(AppLanguage.french.locale))))
        XCTAssertTrue(french.hasSuffix(" points"))
    }
}
