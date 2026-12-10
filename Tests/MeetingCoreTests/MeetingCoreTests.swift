import Foundation
import XCTest
@testable import MeetingCore
final class MeetingCoreTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 100_000)
    func testSelectsEarliestValidTimedEvent() {
        func meeting(_ id: String, _ offset: Double, _ allDay: Bool = false, _ invalid: Bool = false) -> Meeting {
            let start = now.addingTimeInterval(offset)
            return Meeting(id: id, title: id, start: start, end: start.addingTimeInterval(1800),
                           allDay: allDay, declinedOrCanceled: invalid)
        }
        XCTAssertEqual(nextMeeting([meeting("later", 200), meeting("ongoing", -20),
            meeting("all day", 30, true), meeting("declined", 40, false, true),
            meeting("winner", 90)], after: now)?.id, "winner")
        XCTAssertNil(nextMeeting([meeting("ongoing", -20)], after: now))
    }
    func testCountdown() {
        XCTAssertEqual(countdown(to: now.addingTimeInterval(61), from: now), "in 2m")
        XCTAssertEqual(countdown(to: now.addingTimeInterval(3650), from: now), "in 1h 1m")
        XCTAssertEqual(countdown(to: now.addingTimeInterval(-59), from: now), "Now")
    }
    func testDestinationRestrictions() {
        XCTAssertNotNil(chatGPTDestination(" https://chatgpt.com/c/example "))
        for unsafe in ["https://chatgpt.com.evil.test", "http://chatgpt.com",
            "https://someone@chatgpt.com/", "https://chatgpt.com:8443/", "file:///etc/passwd", ""] {
            XCTAssertNil(chatGPTDestination(unsafe), unsafe)
        }
    }
}
