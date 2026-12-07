import XCTest
@testable import MoonlitOrder

final class RoomCodeTests: XCTestCase {

    func testMakeIsSixDigits() {
        for _ in 0..<200 {
            let code = RoomCode.make()
            XCTAssertEqual(code.count, RoomCode.length)
            XCTAssertEqual(RoomCode.normalize(code), code)
        }
    }

    func testNormalizeKeepsOnlyDigits() {
        XCTAssertEqual(RoomCode.normalize("482 913"), "482913")
        XCTAssertEqual(RoomCode.normalize(" 482-913\n"), "482913")
        // 전각 · 아랍 숫자로 쳐도 같은 코드다
        XCTAssertEqual(RoomCode.normalize("４８２９１３"), "482913")
        XCTAssertEqual(RoomCode.normalize("٤٨٢٩١٣"), "482913")
    }

    func testNormalizeRejectsWrongLength() {
        XCTAssertNil(RoomCode.normalize(""))
        XCTAssertNil(RoomCode.normalize("48291"))
        XCTAssertNil(RoomCode.normalize("4829133"))
        XCTAssertNil(RoomCode.normalize("abcdef"))
    }

    func testGroupIsNeverZeroAndDistinct() {
        XCTAssertNotEqual(RoomCode.group(for: "100000"), 0)
        XCTAssertNotEqual(RoomCode.group(for: "482913"), RoomCode.group(for: "482914"))
    }

    func testSpaced() {
        XCTAssertEqual(RoomCode.spaced("482913"), "482 913")
    }
}
