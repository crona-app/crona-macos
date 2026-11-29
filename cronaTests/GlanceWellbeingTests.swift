import XCTest
@testable import crona

@MainActor
final class GlanceWellbeingTests: DaemonTestCase {
    func testNoCheckInShowsSevenDayAverageGauges() throws {
        let rollup = try decodeRollup()
        let metrics = GlanceWellbeingPresentation(checkIn: nil, rollup: rollup, settings: CronaCoreSettings()).metrics
        XCTAssertEqual(metrics.map(\.value), ["3.5/5", "4.0/5", "7h30m", "2h0m"])
        XCTAssertEqual(metrics.map(\.fraction), [0.7, 0.8, 0.9375, 0.5])
    }

    func testDailyValuesKeepAveragesAndDoNotFillMissingSleepFromHistory() throws {
        let entry = CronaDailyCheckIn(date: "2001-02-03", mood: 5, energy: 2,
            sleepHours: nil, sleepScore: nil, screenTimeMinutes: 300, notes: "Rest", createdAt: nil, updatedAt: nil)
        let metrics = GlanceWellbeingPresentation(checkIn: entry, rollup: try decodeRollup(), settings: CronaCoreSettings()).metrics
        XCTAssertEqual(metrics.map(\.value), ["5/5", "2/5", "—", "+1h0m"])
        XCTAssertEqual(metrics[0].comparison, "7d 3.5/5")
        XCTAssertEqual(metrics[2].comparison, "7d 7h30m")
        XCTAssertEqual(metrics[3].fraction, 0)
        XCTAssertNil(metrics[2].fraction)
    }

    func testGaugeTargetsFollowCoreSettingsAndClampAtOne() throws {
        let settings = try JSONDecoder().decode(CronaCoreSettings.self,
            from: Data(#"{"sleepTargetMinutes":360,"screenTimeLimitMinutes":180}"#.utf8))
        let metrics = GlanceWellbeingPresentation(checkIn: nil, rollup: try decodeRollup(), settings: settings).metrics
        XCTAssertEqual(metrics[2].fraction, 1)
        XCTAssertEqual(metrics[3].value, "1h0m")
        XCTAssertEqual(metrics[3].fraction ?? -1, 1.0 / 3.0, accuracy: 0.001)
    }

    func testMissingAveragesAreUnavailableRatherThanZero() throws {
        let rollup = try JSONDecoder().decode(CronaWellbeingRollup.self, from: Data("{}".utf8))
        let metrics = GlanceWellbeingPresentation(checkIn: nil, rollup: rollup, settings: CronaCoreSettings()).metrics
        XCTAssertTrue(metrics.allSatisfy { $0.value == "—" && $0.fraction == nil })
    }

    func testRollupUsesSelectedDayAndSixPrecedingDays() async throws {
        let (connection, transport) = try await issueCreatorConnection()
        defer { connection.stop() }
        transport.libraryFixtures["metrics.rollup"] = ["averageMood": 3.5]
        let model = GlanceWellbeingModel(daemonConnection: connection)
        await model.refresh(date: "2001-02-03")
        XCTAssertEqual(model.rollup?.averageMood, 3.5)
        let request = try XCTUnwrap(transport.requests.last { $0.method == "metrics.rollup" })
        XCTAssertEqual(request.params["start"]?.stringValue, "2001-01-28")
        XCTAssertEqual(request.params["end"]?.stringValue, "2001-02-03")
        transport.failedLibraryMethods.insert("metrics.rollup")
        await model.refresh(date: "2001-02-02")
        XCTAssertNil(model.rollup)
        XCTAssertNotNil(model.error)
        XCTAssertFalse(model.isLoading)
    }

    private func decodeRollup() throws -> CronaWellbeingRollup {
        try JSONDecoder().decode(CronaWellbeingRollup.self, from: Data(#"{"averageMood":3.5,"averageEnergy":4,"averageSleepHours":7.5,"averageScreenTimeMinutes":120}"#.utf8))
    }
}
