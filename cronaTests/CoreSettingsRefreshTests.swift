import Combine
import XCTest
@testable import crona

@MainActor
final class CoreSettingsRefreshTests: DaemonTestCase {
    func testChangeQueuedAtPublicationStillGetsItsOwnFreshRead() async throws {
        let (connection, transport) = try await issueCreatorConnection()
        defer { connection.stop() }
        let settings = CoreSettingsService(daemonConnection: connection)
        var followup: Task<Bool, Never>?
        let observation = settings.$settings.dropFirst().sink { _ in
            guard followup == nil else { return }
            transport.awayModeEnabled = true
            followup = Task { await settings.refreshAfterChange() }
        }
        await settings.refresh()
        let task = try XCTUnwrap(followup)
        let ready = await task.value
        XCTAssertTrue(ready)
        XCTAssertTrue(settings.settings.awayModeEnabled)
        withExtendedLifetime(observation) {}
    }

    func testChangedSettingsDiscardOldReplyAndQueueFreshRead() async throws {
        let (connection, transport) = try await issueCreatorConnection()
        defer { connection.stop() }
        let settings = CoreSettingsService(daemonConnection: connection)
        transport.heldRequestKeys.insert("settings.get_all")
        let count = transport.methods.filter { $0 == "settings.get_all" }.count
        let old = Task { await settings.refresh() }
        await waitForIssueCreator { transport.methods.filter { $0 == "settings.get_all" }.count > count }
        transport.awayModeEnabled = true
        let changed = Task { await settings.refreshAfterChange() }
        await settleAsyncTasks()
        transport.releaseRequests("settings.get_all")
        await old.value
        let success = await changed.value
        XCTAssertTrue(success)
        XCTAssertTrue(settings.settings.awayModeEnabled)
        XCTAssertGreaterThanOrEqual(transport.methods.filter { $0 == "settings.get_all" }.count - count, 2)
    }

    func testFreshReadFailureIsExplicit() async throws {
        let (connection, transport) = try await issueCreatorConnection()
        defer { connection.stop() }
        let settings = CoreSettingsService(daemonConnection: connection)
        transport.failedLibraryMethods.insert("settings.get_all")
        let success = await settings.refreshAfterChange()
        XCTAssertFalse(success)
        XCTAssertNotNil(settings.lastErrorDescription)
    }
}
