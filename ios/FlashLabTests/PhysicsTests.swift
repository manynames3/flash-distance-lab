import XCTest
@testable import FlashLab

final class PhysicsTests: XCTestCase {
    private func stops(_ a: Double, _ b: Double, _ r: Double) -> Double {
        log2(Physics.irradiance(a, radius: r) / Physics.irradiance(b, radius: r))
    }

    func testBareFlashFollowsInverseSquare() {
        XCTAssertEqual(stops(2, 4, 0), 2, accuracy: 1e-9)
    }

    func testBigBoxBendsUpCloseButNotFarAway() {
        let close = stops(2, 4, 2)
        XCTAssert(close > 1.2 && close < 1.8, "4 ft box from 4 ft to 2 ft gains about 1.5 stops, got \(close)")
        XCTAssertEqual(stops(40, 80, 2), 2, accuracy: 0.01)
    }

    func testMeterShowsNominalStopsAndTenths() {
        XCTAssertEqual(Physics.reading(0).fNumber, "f/5.6")
        XCTAssertEqual(Physics.reading(1).fNumber, "f/8")
        XCTAssertEqual(Physics.reading(1 + 1.0 / 3).tenth, 3)
        XCTAssert(Physics.reading(-6).isUnder)
    }

    func testPowerLabelsCountInThirds() {
        XCTAssertEqual(Physics.powerLabel(-4), "1/16")
        XCTAssertEqual(Physics.powerLabel(-4 + 1.0 / 3), "1/16 +0.3")
        XCTAssertEqual(Physics.powerLabel(-4 + 2.0 / 3), "1/16 +0.7")
    }

    func testDoublingDistanceNeedsTwoMoreStops() {
        let m = LabModel()
        m.reset()
        m.distance = 8
        XCTAssertEqual(m.neededPower, -2, accuracy: 1e-9)
        m.power = -2
        XCTAssertEqual(m.subjectStops, 0, accuracy: 1e-9)
        XCTAssert(m.done.contains(0))
        m.startOver()
    }
}
