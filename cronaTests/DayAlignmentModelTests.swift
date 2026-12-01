import XCTest
@testable import crona

@MainActor
final class DayAlignmentModelTests: DaemonTestCase {
    func testLoadedNullIsNotLoadingAndMissingRowIsAnError() async throws {
        let (connection, transport) = try await issueCreatorConnection()
        defer { connection.stop() }
        let model = DayAlignmentModel(connection: connection, reconcileSettings: { true })
        model.setActive(true)
        await model.select(date: "2001-02-02")
        guard case .loaded(let day) = model.selectedState else { return XCTFail("Expected loaded no-work") }
        XCTAssertNil(day.score)
        transport.libraryFixtures["dashboard.day_alignment_range"] = [Any]()
        await model.select(date: "2001-02-01")
        guard case .failed = model.selectedState else { return XCTFail("Missing day must fail") }
    }

    func testOldSelectionAndClosedGlanceCannotPublish() async throws {
        let (connection, transport) = try await issueCreatorConnection()
        defer { connection.stop() }
        let model = DayAlignmentModel(connection: connection, reconcileSettings: { true })
        model.setActive(true)
        transport.heldRequestKeys.insert("dashboard.day_alignment_range:2001-02-01")
        let old = Task { await model.select(date: "2001-02-01") }
        await waitForIssueCreator { transport.requests.contains { $0.params["start"]?.stringValue == "2001-02-01" } }
        await model.select(date: "2001-02-02")
        transport.releaseRequests("dashboard.day_alignment_range:2001-02-01")
        await old.value
        XCTAssertEqual(model.selectedDay?.date, "2001-02-02")
        transport.heldRequestKeys.insert("dashboard.day_alignment_range:2001-02-01")
        let closed = Task { await model.select(date: "2001-02-01") }
        await waitForIssueCreator { model.selectedState == .loading }
        model.setActive(false)
        transport.releaseRequests("dashboard.day_alignment_range:2001-02-01")
        await closed.value
        XCTAssertEqual(model.selectedState, .idle)
        XCTAssertEqual(model.state(for: "2001-02-01"), .idle)
    }

    func testSettingsInvalidationReloadsRegisteredMonthWithoutDateChange() async throws {
        let (connection, transport) = try await issueCreatorConnection()
        defer { connection.stop() }
        let settings = CoreSettingsService(daemonConnection: connection)
        let model = DayAlignmentModel(connection: connection, reconcileSettings: { await settings.refreshAfterChange() })
        model.setActive(true)
        transport.alignmentDays["2001-02-01"] = DayAlignmentFixtures.dayJSON(date: "2001-02-01", score: 88)
        await model.setCalendarDates(["2001-02-01", "2001-02-02"])
        XCTAssertEqual(model.state(for: "2001-02-01").day?.score, 88)
        transport.alignmentDays["2001-02-01"] = DayAlignmentFixtures.dayJSON(date: "2001-02-01", score: 0)
        try postDaemonEvent(#"{"type":"settings.changed","payload":{}}"#)
        await waitForIssueCreator { model.state(for: "2001-02-01").day?.score == 0 }
        XCTAssertEqual(model.state(for: "2001-02-02").day?.status, .notAssessed)
    }

    func testCalendarAndTodayRequestsHaveIndependentSlots() async throws {
        let (connection, transport) = try await issueCreatorConnection()
        defer { connection.stop() }
        let model = DayAlignmentModel(connection: connection, reconcileSettings: { true })
        model.setActive(true)
        transport.heldRequestKeys.insert("dashboard.day_alignment_range:2001-02-01")
        let calendar = Task { await model.setCalendarDates(["2001-02-01"]) }
        await waitForIssueCreator { transport.requests.contains { $0.params["start"]?.stringValue == "2001-02-01" } }
        await model.refreshToday()
        transport.releaseRequests("dashboard.day_alignment_range:2001-02-01")
        await calendar.value
        XCTAssertNotNil(model.todayDay)
        XCTAssertNotNil(model.state(for: "2001-02-01").day)
    }
}
