import XCTest
@testable import eventide_ios

final class CalendarPermissionTests: XCTestCase {
    func testCreateCalendarRequestsFullAccess() {
        assertPermissionRequest(.fullAccess) { api, completion in
            api.createCalendar(title: "Test calendar", color: 0, in: nil, completion: completion)
        }
    }

    func testRetrieveCalendarsRequestsFullAccess() {
        assertPermissionRequest(.fullAccess) { api, completion in
            api.retrieveCalendars(onlyWritable: false, from: nil, completion: completion)
        }
    }

    func testRetrieveAccountsRequestsFullAccess() {
        assertPermissionRequest(.fullAccess) { api, completion in
            api.retrieveAccounts(completion: completion)
        }
    }

    func testUpdateCalendarRequestsFullAccess() {
        assertPermissionRequest(.fullAccess) { api, completion in
            api.updateCalendar(withId: "calendar", title: "Updated calendar", color: 0, completion: completion)
        }
    }

    func testDeleteCalendarRequestsFullAccess() {
        assertPermissionRequest(.fullAccess) { api, completion in
            api.deleteCalendar("calendar", completion: completion)
        }
    }

    func testCreateEventInSpecifiedCalendarRequestsFullAccess() {
        assertPermissionRequest(.fullAccess) { api, completion in
            api.createEvent(
                calendarId: "calendar",
                title: "Test event",
                startDate: 0,
                endDate: 3_600_000,
                isAllDay: false,
                description: nil,
                url: nil,
                location: nil,
                reminders: nil,
                completion: completion
            )
        }
    }

    func testCreateEventInDefaultCalendarRequestsWriteOnlyAccess() {
        assertPermissionRequest(.writeOnly) { api, completion in
            api.createEventInDefaultCalendar(
                title: "Test event",
                startDate: 0,
                endDate: 3_600_000,
                isAllDay: false,
                description: nil,
                url: nil,
                location: nil,
                reminders: nil,
                completion: completion
            )
        }
    }

    func testCreateEventThroughNativePlatformMakesNoPermissionRequest() {
        let permissions = RecordingPermissionHandler()
        let api = CalendarImplem(easyEventStore: MockEasyEventStoreCanceled(), permissionHandler: permissions)
        let completed = expectation(description: "The native editor reports cancellation")

        api.createEventThroughNativePlatform(
            title: nil,
            startDate: nil,
            endDate: nil,
            isAllDay: nil,
            description: nil,
            url: nil,
            location: nil,
            reminders: nil
        ) { result in
            self.assertErrorCode("USER_CANCELED", in: result)
            completed.fulfill()
        }

        wait(for: [completed], timeout: 5)
        XCTAssertTrue(permissions.requestedAccessLevels.isEmpty)
    }

    func testRetrieveEventsRequestsFullAccess() {
        assertPermissionRequest(.fullAccess) { api, completion in
            api.retrieveEvents(calendarId: "calendar", startDate: 0, endDate: 3_600_000, completion: completion)
        }
    }

    func testUpdateEventRequestsFullAccess() {
        assertPermissionRequest(.fullAccess) { api, completion in
            api.updateEvent(
                withId: "event",
                calendarId: "calendar",
                title: "Updated event",
                startDate: 0,
                endDate: 3_600_000,
                isAllDay: false,
                description: nil,
                url: nil,
                location: nil,
                reminders: nil,
                completion: completion
            )
        }
    }

    func testDeleteEventRequestsFullAccess() {
        assertPermissionRequest(.fullAccess) { api, completion in
            api.deleteEvent(withId: "event", completion: completion)
        }
    }

    func testCreateReminderRequestsFullAccess() {
        assertPermissionRequest(.fullAccess) { api, completion in
            api.createReminder(600, forEventId: "event", completion: completion)
        }
    }

    func testDeleteReminderRequestsFullAccess() {
        assertPermissionRequest(.fullAccess) { api, completion in
            api.deleteReminder(600, withEventId: "event", completion: completion)
        }
    }

    private func assertPermissionRequest<Value>(
        _ expected: AccessLevel,
        file: StaticString = #filePath,
        line: UInt = #line,
        _ call: (CalendarImplem, @escaping (Result<Value, Error>) -> Void) -> Void
    ) {
        let permissions = RecordingPermissionHandler()
        let api = CalendarImplem(easyEventStore: MockEasyEventStore(), permissionHandler: permissions)
        let completed = expectation(description: "The operation returns the permission refusal")

        call(api) { result in
            self.assertErrorCode("ACCESS_REFUSED", in: result, file: file, line: line)
            completed.fulfill()
        }

        wait(for: [completed], timeout: 5)
        XCTAssertEqual(permissions.requestedAccessLevels, [expected], file: file, line: line)
    }

    private func assertErrorCode<Value>(
        _ expected: String,
        in result: Result<Value, Error>,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        switch result {
        case .success:
            XCTFail("Expected \(expected), but the operation succeeded", file: file, line: line)
        case .failure(let error):
            XCTAssertEqual((error as? PigeonError)?.code, expected, file: file, line: line)
        }
    }
}

private final class RecordingPermissionHandler: PermissionHandlerProtocol {
    private(set) var requestedAccessLevels: [AccessLevel] = []

    func checkCalendarAccessThenExecute(
        _ accessLevel: AccessLevel,
        onPermissionGranted: @escaping () -> Void,
        onPermissionRefused: @escaping () -> Void,
        onPermissionError: @escaping (any Error) -> Void
    ) {
        requestedAccessLevels.append(accessLevel)
        onPermissionRefused()
    }
}
