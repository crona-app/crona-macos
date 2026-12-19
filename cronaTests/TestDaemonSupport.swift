import Foundation
import XCTest
@testable import crona

/// Shared helpers for tests that drive app state against an in-memory daemon transport.
@MainActor
class DaemonTestCase: XCTestCase {
    final func waitForIssueCreator(_ condition: @escaping () -> Bool) async {
        for _ in 0..<200 {
            if condition() { return }
            try? await Task.sleep(for: .milliseconds(10))
        }
        XCTFail("Issue creator operation did not complete")
    }

    final func issueCreatorConnection() async throws -> (DaemonConnectionService, IssueCreatorTestTransport) {
        let directory = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: directory) }
        try Data(#"{"transport":"unix","endpoint":"/tmp/issue-creator-test.sock"}"#.utf8)
            .write(to: directory.appendingPathComponent("kernel.json"))
        let discovery = KernelDiscoveryService(configLoader: CronaConfigLoader(bundle: TestBundle.info([
            "CRONA_APP_ENV": "development", "CRONA_DAEMON_LABEL": "crona",
            "CRONA_RUNTIME_DIR": directory.path, "CRONA_KERNEL_EXECUTABLE": "crona-daemon",
            "CRONA_KERNEL_DEV_EXECUTABLE": "crona-daemon-dev"
        ]), environmentProvider: { [:] }))
        let transport = IssueCreatorTestTransport()
        let connection = DaemonConnectionService(kernelDiscovery: discovery,
            clientFactory: { _ in CronaDaemonClient(transport: transport) })
        connection.start()
        await waitForIssueCreator { connection.connectionState == .connected }
        await settleAsyncTasks()
        return (connection, transport)
    }

    /// Preferences backed by a throwaway suite so tests never write the dev app's real defaults.
    final func isolatedPreferences() -> PreferencesService {
        let suiteName = "cronaTests.\(UUID().uuidString)"
        addTeardownBlock { UserDefaults.standard.removePersistentDomain(forName: suiteName) }
        return PreferencesService(defaults: UserDefaults(suiteName: suiteName)!)
    }

    final func postDaemonEvent(_ json: String) throws {
        let event = try JSONDecoder().decode(CronaProtocolEvent.self, from: Data(json.utf8))
        NotificationCenter.default.post(name: .cronaDaemonEventReceived, object: event)
    }

    final func settleAsyncTasks() async {
        for _ in 0..<6 {
            await Task.yield()
        }
    }
}

final class IssueCreatorTestTransport: CronaDaemonTransport {
    var eventContinuations: [AsyncThrowingStream<CronaProtocolEvent, Error>.Continuation] = []
    let logicalDate = "2001-02-03"
    private(set) var requests: [RequestWithParamsProbe] = []
    var methods: [String] { requests.map(\.method) }
    var suspendRefresh = false
    var failCreation = false
    var failEnd = false
    var hasAdhocSession = false
    var timerStateFixture: [String: Any]?
    var failExtend = false
    var provideDestinations = false
    var creationStatus = "planned"
    var createdFixture: [String: Any]?
    var failStatusChange = false
    var failStart = false
    var suspendStart = false
    var calendarHeatmapFixture = false
    var calendarMetricFixture = "focus_score"
    var awayModeEnabled = false
    var restSpecificDatesFixture: [String] = []
    var awayDatesFixture: [String] = []
    var healthTimezone: String?
    var healthDate: String?
    var todaySummaryIssuesFixture: [[String: Any]] = []
    var planEntriesFixture: [[String: Any]] = []
    var checkInByDate: [String: [String: Any]] = [:]
    var failCheckIn = false
    var libraryFixtures: [String: Any] = [:]
    var failedLibraryMethods: Set<String> = []
    var alignmentDays: [String: [String: Any]] = [:]
    var alignmentSummaries: [String: [String: Any]] = [:]
    var heldRequestKeys: Set<String> = []
    private var heldRequests: [String: [CheckedContinuation<Void, Never>]] = [:]

    func releaseRequests(_ key: String) {
        heldRequestKeys.remove(key)
        let waiting = heldRequests.removeValue(forKey: key) ?? []
        for continuation in waiting { continuation.resume() }
    }

    var suspendCheckInRange = false
    private var checkInRangeContinuation: CheckedContinuation<Void, Never>?

    func resumeCheckInRange() {
        suspendCheckInRange = false
        checkInRangeContinuation?.resume()
        checkInRangeContinuation = nil
    }

    var failCarry = false
    var provideInbox = false
    var captureProposalsFixture: [[String: Any]] = []
    var failCaptureImport = false
    var failCaptureParse = false
    var captureParseReturnsNull = false
    var tagsFixture: [[String: Any]] = []
    var failTagList = false
    var failListAllIssues = false
    var failTagSet = false
    var tagFiltersFixture: [String: String]?
    var distributionRowsFixture: [[String: Any]] = []
    var suspendCaptureImport = false
    private var captureImportContinuation: CheckedContinuation<Void, Never>?
    private(set) var lastImportProposalCount: Int?
    var failCarryUndo = false
    var suspendCarry = false
    private var carryContinuation: CheckedContinuation<Void, Never>?
    var refreshContinuation: CheckedContinuation<Void, Never>?
    private var startContinuation: CheckedContinuation<Void, Never>?

    func resumeRefresh() {
        suspendRefresh = false
        refreshContinuation?.resume()
        refreshContinuation = nil
    }

    func resumeCarry() {
        suspendCarry = false
        carryContinuation?.resume()
        carryContinuation = nil
    }

    func resumeCaptureImport() {
        suspendCaptureImport = false
        captureImportContinuation?.resume()
        captureImportContinuation = nil
    }

    func resumeStart() {
        suspendStart = false
        startContinuation?.resume()
        startContinuation = nil
    }

    func send(_ request: Data) async throws -> Data {
        var object = try JSONSerialization.jsonObject(with: request) as! [String: Any]
        object["params"] = object["params"] ?? [:]
        let probe = try JSONDecoder().decode(RequestWithParamsProbe.self,
            from: JSONSerialization.data(withJSONObject: object))
        requests.append(probe)
        let result: Any
        if failedLibraryMethods.contains(probe.method) { throw NSError(domain: "LibraryTests", code: 1) }
        switch probe.method {
        case "checkin.range":
            let start = probe.params["start"]?.stringValue ?? ""
            let end = probe.params["end"]?.stringValue ?? ""
            let snapshot = checkInByDate.filter { $0.key >= start && $0.key <= end }.map(\.value)
            if suspendCheckInRange { await withCheckedContinuation { checkInRangeContinuation = $0 } }
            result = snapshot
        case "checkin.upsert":
            if failCheckIn { throw NSError(domain: "WellbeingTests", code: 1) }
            let params = object["params"] as! [String: Any]
            checkInByDate[params["date"] as! String] = params
            result = params
        case "checkin.delete":
            checkInByDate[probe.params["date"]?.stringValue ?? ""] = nil
            result = ["ok": true]
        case let method where libraryFixtures[method] != nil:
            result = libraryFixtures[method]!

        case "metrics.range":
            result = [Any]()
        case "dashboard.day_alignment_range":
            var date = probe.params["start"]?.stringValue ?? logicalDate
            let end = probe.params["end"]?.stringValue ?? date
            var days: [[String: Any]] = []
            while date <= end && days.count < 1000 {
                var day = alignmentDays[date] ?? DayAlignmentFixtures.dayJSON(date: date, score: nil,
                    plan: nil, rhythm: nil, status: "not_assessed", reasons: ["no_work"])
                if alignmentDays[date] == nil { day["workedSeconds"] = 0 }
                days.append(day)
                guard let next = CronaCalendarDate.adding(days: 1, to: date) else { break }
                date = next
            }
            result = days
        case "dashboard.day_alignment":
            let start = probe.params["start"]?.stringValue ?? logicalDate
            let end = probe.params["end"]?.stringValue ?? start
            result = alignmentSummaries["\(start):\(end)"] ?? DayAlignmentFixtures.summaryJSON(start: start, end: end, score: nil)
        case "health.get":
            result = ["status": "ok", "db": true, "ok": 1, "uptime": 1,
                "currentDate": healthDate ?? logicalDate, "timezone": healthTimezone ?? "Asia/Kolkata"] as [String: Any]
        case "kernel.info.get":
            result = ["pid": 1, "protocolVersion": CronaProtocolVersion.current.rawValue] as [String: Any]
        case "issue.create", "issue.update", "issue.set_todo", "issue.clear_todo":
            if probe.method == "issue.create", failCreation {
                throw NSError(domain: "IssueCreatorTests", code: 1)
            }
            let issue: [String: Any] = ["id": 42, "streamId": 7, "title": "New", "status": creationStatus,
                "workedSeconds": 0, "pinnedDaily": false,
                "todoForDate": probe.params["todoForDate"]?.stringValue as Any? ?? NSNull()]
            if probe.method == "issue.create" { createdFixture = issue }
            result = issue
        case "issue.today_summary":
            if suspendRefresh {
                await withCheckedContinuation { refreshContinuation = $0 }
            }
            result = ["date": healthDate ?? logicalDate, "totalIssues": todaySummaryIssuesFixture.count,
                "issues": todaySummaryIssuesFixture,
                "totalEstimatedMinutes": 0, "completedIssues": 0,
                "abandonedIssues": 0, "workedSeconds": 0] as [String: Any]
        case "daily_plan.get":
            var plan: [String: Any] = ["id": "plan", "date": probe.params["date"]?.stringValue ?? logicalDate,
                "createdAt": "", "updatedAt": ""]
            if !planEntriesFixture.isEmpty { plan["entries"] = planEntriesFixture }
            result = plan
        case "timer.get_state":
            if let timerStateFixture {
                result = timerStateFixture
            } else if hasAdhocSession {
                result = ["state": "running", "sessionId": "adhoc-test", "adhoc": true, "elapsedSeconds": 901] as [String: Any]
            } else {
                result = ["state": "idle"]
            }
        case "timer.start":
            if suspendStart {
                await withCheckedContinuation { startContinuation = $0 }
            }
            if failStart { throw NSError(domain: "FocusStartTests", code: 1) }
            result = ["state": "idle"]
        case "settings.away_mode":
            awayModeEnabled = probe.params["enabled"]?.boolValue == true
            result = ["ok": true]
        case "settings.get_all":
            var local: [String: Any] = [
                "calendarHeatmap": calendarHeatmapFixture, "calendarMetric": calendarMetricFixture,
                "awayModeEnabled": awayModeEnabled, "awayDates": awayDatesFixture,
                "restSpecificDates": restSpecificDatesFixture
            ]
            if let tagFiltersFixture { local["tagFilters"] = tagFiltersFixture }
            result = ["local": local]
        case "settings.patch" where probe.params["key"]?.stringValue == "calendarHeatmap":
            calendarHeatmapFixture = probe.params["value"]?.boolValue ?? false
            result = ["ok": true]
        case "settings.patch" where probe.params["key"]?.stringValue == "calendarMetric":
            calendarMetricFixture = probe.params["value"]?.stringValue ?? "focus_score"
            result = ["ok": true]
        case "settings.patch" where probe.params["key"]?.stringValue == "tagFilters":
            if case let .object(values)? = probe.params["value"] {
                tagFiltersFixture = values.compactMapValues(\.stringValue)
            }
            result = ["ok": true]
        case "tag.list":
            if failTagList { throw NSError(domain: "TagsTests", code: 1) }
            result = tagsFixture
        case "issue.tags.set" where failTagSet, "habit.tags.set" where failTagSet:
            throw NSError(domain: "TagsTests", code: 2)
        case "issue.tags.set":
            result = ["id": probe.params["id"]?.intValue ?? 0, "streamId": 7, "title": "Tagged", "status": "ready",
                "workedSeconds": 0, "pinnedDaily": false, "tags": probe.params["tags"]?.stringArrayValue ?? []]
                as [String: Any]
        case "habit.tags.set":
            result = ["id": probe.params["id"]?.intValue ?? 0]
        case "dashboard.distribution":
            result = ["startDate": probe.params["start"]?.stringValue ?? "", "endDate": probe.params["end"]?.stringValue ?? "",
                "groupBy": probe.params["groupBy"]?.stringValue ?? "", "totalSeconds": 0, "rows": distributionRowsFixture]
                as [String: Any]
        case "timer.extend":
            if failExtend { throw NSError(domain: "PopupTests", code: 1) }
            result = timerStateFixture ?? ["state": "idle"]
        case "timer.end":
            if failEnd { throw NSError(domain: "AdhocTests", code: 1) }
            hasAdhocSession = false
            timerStateFixture = nil
            result = ["state": "idle"]
        case "issue.list_all":
            if failListAllIssues { throw NSError(domain: "DailyIssuesTests", code: 1) }
            result = (createdFixture.map { [$0] } ?? []) + todaySummaryIssuesFixture
        case "issue.change_status":
            if failStatusChange { throw NSError(domain: "AdhocTests", code: 2) }
            var issue = createdFixture ?? [:]
            issue["status"] = probe.params["status"]?.stringValue ?? "ready"
            createdFixture = issue
            result = issue
        case "habit.create", "habit.update":
            result = ["id": probe.params["id"]?.intValue ?? 9, "streamId": probe.params["streamId"]?.intValue ?? 7,
                "name": probe.params["name"]?.stringValue ?? "", "scheduleType": "daily", "weekdays": [Int](),
                "active": true, "repoId": 3, "repoName": "Repo", "streamName": "Stream"] as [String: Any]
        case "habit.delete", "issue.delete":
            result = ["ok": true]
        case "issue.capture.parse":
            if failCaptureParse { throw NSError(domain: "IssueCaptureTests", code: 2) }
            result = captureParseReturnsNull ? NSNull() : captureProposalsFixture
        case "issue.capture.import":
            if suspendCaptureImport {
                await withCheckedContinuation { captureImportContinuation = $0 }
            }
            if failCaptureImport { throw NSError(domain: "IssueCaptureTests", code: 1) }
            if case let .array(proposals)? = probe.params["proposals"] { lastImportProposalCount = proposals.count }
            result = ["issues": [Any]()]
        case "issue.move":
            result = ["id": probe.params["id"]?.intValue ?? 0, "streamId": probe.params["streamId"]?.intValue ?? 7,
                "title": probe.params["title"]?.stringValue ?? "", "status": "backlog", "workedSeconds": 0,
                "pinnedDaily": false] as [String: Any]
        case "issue.carry", "issue.carry.undo":
            if probe.method == "issue.carry", suspendCarry {
                await withCheckedContinuation { carryContinuation = $0 }
            }
            if probe.method == "issue.carry" ? failCarry : failCarryUndo {
                throw NSError(domain: "CarryOverTests", code: 1)
            }
            result = ["id": probe.params["id"]?.intValue ?? 0, "streamId": 7, "title": "Carried",
                "status": "planned", "workedSeconds": 0, "pinnedDaily": false] as [String: Any]
        case "checkin.get":
            if failCheckIn { throw NSError(domain: "WellbeingTests", code: 1) }
            result = checkInByDate[probe.params["date"]?.stringValue ?? ""] ?? NSNull()
        case "habit.complete":
            result = ["id": 1, "habitId": probe.params["habitId"]?.intValue ?? 0,
                "date": probe.params["date"]?.stringValue ?? "", "status": "completed"] as [String: Any]
        case "habit.list_due":
            result = [Any]()
        case "repo.list":
            result = (provideDestinations ? [["id": 3, "name": "Repo"]] : [])
                + (provideInbox ? [["id": 90, "name": "Inbox", "system": true] as [String: Any]] : [])
        case "stream.list":
            if probe.params["repoId"]?.intValue == 90 {
                result = [["id": 91, "repoId": 90, "name": "Inbox", "system": true] as [String: Any]]
            } else {
                result = provideDestinations ? [["id": 7, "repoId": 3, "name": "Stream"]] : []
            }
        default:
            result = NSNull()
        }
        let datedKey = probe.method + ":" + (probe.params["start"]?.stringValue ?? "")
        let holdKey = heldRequestKeys.contains(datedKey) ? datedKey : probe.method
        if heldRequestKeys.contains(holdKey) {
            await withCheckedContinuation { heldRequests[holdKey, default: []].append($0) }
        }
        return try JSONSerialization.data(withJSONObject: ["id": object["id"]!, "result": result])
    }

    func openEventStream(with request: Data) async throws -> AsyncThrowingStream<CronaProtocolEvent, Error> {
        AsyncThrowingStream { continuation in
            eventContinuations.append(continuation)
        }
    }
}

final class TestBundle: Bundle, @unchecked Sendable {
    private let values: [String: Any]

    init(values: [String: Any]) {
        self.values = values
        super.init()
    }

    static func info(_ values: [String: Any]) -> Bundle {
        TestBundle(values: values)
    }

    override func object(forInfoDictionaryKey key: String) -> Any? {
        values[key]
    }
}

struct RequestWithParamsProbe: Decodable {
    let id: String
    let method: String
    let params: [String: JSONScalar]
}

enum JSONScalar: Decodable {
    case string(String)
    case int(Int)
    case bool(Bool)
    case array([JSONScalar])
    case object([String: JSONScalar])
    case null

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let int = try? container.decode(Int.self) {
            self = .int(int)
        } else if let bool = try? container.decode(Bool.self) {
            self = .bool(bool)
        } else if let array = try? container.decode([JSONScalar].self) {
            self = .array(array)
        } else if let object = try? container.decode([String: JSONScalar].self) {
            self = .object(object)
        } else {
            self = .string(try container.decode(String.self))
        }
    }

    var stringValue: String? {
        if case let .string(value) = self { return value }
        return nil
    }

    var intValue: Int? {
        if case let .int(value) = self { return value }
        return nil
    }

    var stringArrayValue: [String]? {
        if case let .array(values) = self { return values.compactMap(\.stringValue) }
        return nil
    }

    var intArrayValue: [Int]? {
        if case let .array(values) = self { return values.compactMap(\.intValue) }
        return nil
    }

    var boolValue: Bool? {
        if case let .bool(value) = self { return value }
        return nil
    }
}
