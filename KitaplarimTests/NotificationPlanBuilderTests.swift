//
//  NotificationSchedulerPlanTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 06.11.2026.
//

import XCTest
@testable import Kitaplarim

final class NotificationPlanBuilderTests: XCTestCase {

    private var calendar: Calendar!
    private var baseDate: Date! // 2026-11-06 14:00:00 UTC

    override func setUp() {
        super.setUp()
        calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!

        var components = DateComponents()
        components.year = 2026
        components.month = 11
        components.day = 6
        components.hour = 14
        components.minute = 0
        components.second = 0
        baseDate = calendar.date(from: components)!
    }

    override func tearDown() {
        calendar = nil
        baseDate = nil
        super.tearDown()
    }

    // MARK: - Day Key & Identifier Generation

    func test_dayKey_formatsCorrectly() {
        let key = NotificationPlanBuilder.dayKey(for: baseDate, calendar: calendar)
        XCTAssertEqual(key, "20261106")
    }

    func test_dailyReminderIdentifier_formatsCorrectly() {
        let identifier = NotificationPlanBuilder.dailyReminderIdentifier(for: baseDate, calendar: calendar)
        XCTAssertEqual(identifier, "daily-reading-reminder-20261106")
    }

    func test_loanReminderIdentifier_formatsCorrectly() {
        let uuid = UUID(uuidString: "E621E1F8-C36C-495A-93FC-0C247A3E6E5F")!
        let identifier = NotificationPlanBuilder.loanReminderIdentifier(for: uuid)
        XCTAssertEqual(identifier, "loan-E621E1F8-C36C-495A-93FC-0C247A3E6E5F")
    }

    // MARK: - Plan: Not Read Today & Now Before Reminder Time

    func test_plan_whenNotReadToday_andNowBeforeReminder_includesTodayAndNext6Days() {
        // baseDate is 14:00, reminder is at 20:00
        let plan = NotificationPlanBuilder.calculateDailyReminderPlan(
            now: baseDate,
            hour: 20,
            minute: 0,
            lastReadDay: nil,
            daysAhead: 7,
            calendar: calendar
        )

        XCTAssertEqual(plan.count, 7)
        XCTAssertEqual(plan[0].identifier, "daily-reading-reminder-20261106")
        XCTAssertEqual(plan[1].identifier, "daily-reading-reminder-20261107")
        XCTAssertEqual(plan[2].identifier, "daily-reading-reminder-20261108")
        XCTAssertEqual(plan[3].identifier, "daily-reading-reminder-20261109")
        XCTAssertEqual(plan[4].identifier, "daily-reading-reminder-20261110")
        XCTAssertEqual(plan[5].identifier, "daily-reading-reminder-20261111")
        XCTAssertEqual(plan[6].identifier, "daily-reading-reminder-20261112")

        // Verify time components
        for item in plan {
            let comps = calendar.dateComponents([.hour, .minute, .second], from: item.date)
            XCTAssertEqual(comps.hour, 20)
            XCTAssertEqual(comps.minute, 0)
            XCTAssertEqual(comps.second, 0)
        }
    }

    // MARK: - Plan: Not Read Today & Now After Reminder Time

    func test_plan_whenNotReadToday_andNowAfterReminder_skipsToday() {
        // Set now to 21:00, reminder was at 20:00
        var comps = DateComponents()
        comps.year = 2026
        comps.month = 11
        comps.day = 6
        comps.hour = 21
        comps.minute = 0
        let pastDate = calendar.date(from: comps)!

        let plan = NotificationPlanBuilder.calculateDailyReminderPlan(
            now: pastDate,
            hour: 20,
            minute: 0,
            lastReadDay: nil,
            daysAhead: 7,
            calendar: calendar
        )

        // Today is past, so only remaining 6 days are scheduled
        XCTAssertEqual(plan.count, 6)
        XCTAssertEqual(plan[0].identifier, "daily-reading-reminder-20261107")
        XCTAssertFalse(plan.contains { $0.identifier == "daily-reading-reminder-20261106" })
    }

    // MARK: - Plan: Already Read Today

    func test_plan_whenAlreadyReadToday_skipsTodayEvenBeforeReminderTime() {
        // baseDate is 14:00, reminder is at 20:00, but user already read today
        let plan = NotificationPlanBuilder.calculateDailyReminderPlan(
            now: baseDate,
            hour: 20,
            minute: 0,
            lastReadDay: "20261106",
            daysAhead: 7,
            calendar: calendar
        )

        XCTAssertEqual(plan.count, 6)
        XCTAssertEqual(plan[0].identifier, "daily-reading-reminder-20261107")
        XCTAssertFalse(plan.contains { $0.identifier == "daily-reading-reminder-20261106" })
    }

    func test_plan_whenReadYesterday_includesToday() {
        // User last read yesterday: "20261105"
        let plan = NotificationPlanBuilder.calculateDailyReminderPlan(
            now: baseDate,
            hour: 20,
            minute: 0,
            lastReadDay: "20261105",
            daysAhead: 7,
            calendar: calendar
        )

        XCTAssertEqual(plan.count, 7)
        XCTAssertEqual(plan[0].identifier, "daily-reading-reminder-20261106")
    }

    // MARK: - Date Overload Tests

    func test_plan_withLastReadDateOverload() {
        // Last read date is earlier today
        var readComps = DateComponents()
        readComps.year = 2026
        readComps.month = 11
        readComps.day = 6
        readComps.hour = 10
        let readDate = calendar.date(from: readComps)!

        let plan = NotificationPlanBuilder.calculateDailyReminderPlan(
            now: baseDate,
            hour: 20,
            minute: 0,
            lastReadDate: readDate,
            daysAhead: 7,
            calendar: calendar
        )

        XCTAssertEqual(plan.count, 6)
        XCTAssertEqual(plan[0].identifier, "daily-reading-reminder-20261107")
    }

    // MARK: - Edge Cases

    func test_plan_zeroDaysAhead_returnsEmpty() {
        let plan = NotificationPlanBuilder.calculateDailyReminderPlan(
            now: baseDate,
            hour: 20,
            minute: 0,
            daysAhead: 0,
            calendar: calendar
        )
        XCTAssertTrue(plan.isEmpty)
    }

    func test_plan_preservesChronologicalOrder() {
        let plan = NotificationPlanBuilder.calculateDailyReminderPlan(
            now: baseDate,
            hour: 19,
            minute: 30,
            lastReadDay: nil,
            daysAhead: 5,
            calendar: calendar
        )

        XCTAssertEqual(plan.count, 5)
        for i in 1..<plan.count {
            XCTAssertTrue(plan[i].date > plan[i - 1].date)
            let diff = calendar.dateComponents([.day], from: plan[i - 1].date, to: plan[i].date)
            XCTAssertEqual(diff.day, 1)
        }
    }

    // MARK: - Weekday Selection & Filtering Tests

    func test_plan_everyDay_schedulesAllDaysInWindow() {
        let plan = NotificationPlanBuilder.calculateDailyReminderPlan(
            now: baseDate,
            hour: 20,
            minute: 0,
            weekdays: .all,
            lastReadDay: nil,
            daysAhead: 7,
            calendar: calendar
        )

        XCTAssertEqual(plan.count, 7)
        XCTAssertEqual(plan[0].identifier, "daily-reading-reminder-20261106")
        XCTAssertEqual(plan[1].identifier, "daily-reading-reminder-20261107")
        XCTAssertEqual(plan[2].identifier, "daily-reading-reminder-20261108")
        XCTAssertEqual(plan[3].identifier, "daily-reading-reminder-20261109")
        XCTAssertEqual(plan[4].identifier, "daily-reading-reminder-20261110")
        XCTAssertEqual(plan[5].identifier, "daily-reading-reminder-20261111")
        XCTAssertEqual(plan[6].identifier, "daily-reading-reminder-20261112")
    }

    func test_plan_weekdayFiltering_onlySchedulesSelectedDays() {
        // BaseDate is Friday (2026-11-06). We select Mon, Wed, Fri.
        let plan = NotificationPlanBuilder.calculateDailyReminderPlan(
            now: baseDate,
            hour: 20,
            minute: 0,
            weekdays: [.monday, .wednesday, .friday],
            lastReadDay: nil,
            daysAhead: 7,
            calendar: calendar
        )

        // Expected: Fri Nov 06, Mon Nov 09, Wed Nov 11
        XCTAssertEqual(plan.count, 3)
        XCTAssertEqual(plan[0].identifier, "daily-reading-reminder-20261106") // Friday
        XCTAssertEqual(plan[1].identifier, "daily-reading-reminder-20261109") // Monday
        XCTAssertEqual(plan[2].identifier, "daily-reading-reminder-20261111") // Wednesday

        for item in plan {
            let weekday = calendar.component(.weekday, from: item.date)
            // Sunday=1, Monday=2, Wednesday=4, Friday=6
            XCTAssertTrue(weekday == 2 || weekday == 4 || weekday == 6, "Unexpected weekday: \(weekday)")
        }
    }

    func test_plan_singleDay_schedulesOnlyThatDay() {
        // BaseDate is Friday (2026-11-06). Select Monday only.
        let plan = NotificationPlanBuilder.calculateDailyReminderPlan(
            now: baseDate,
            hour: 20,
            minute: 0,
            weekdays: .monday,
            lastReadDay: nil,
            daysAhead: 14,
            calendar: calendar
        )

        // In 14 days starting Friday: Monday Nov 09 and Monday Nov 16
        XCTAssertEqual(plan.count, 2)
        XCTAssertEqual(plan[0].identifier, "daily-reading-reminder-20261109")
        XCTAssertEqual(plan[1].identifier, "daily-reading-reminder-20261116")

        for item in plan {
            let weekday = calendar.component(.weekday, from: item.date)
            XCTAssertEqual(weekday, 2, "Should only schedule on Mondays")
        }
    }

    func test_plan_todaySkippedWhenRead_withWeekdayFiltering() {
        // BaseDate is Friday (2026-11-06). User already read today: "20261106"
        // Weekdays: Mon, Wed, Fri
        let plan = NotificationPlanBuilder.calculateDailyReminderPlan(
            now: baseDate,
            hour: 20,
            minute: 0,
            weekdays: [.monday, .wednesday, .friday],
            lastReadDay: "20261106",
            daysAhead: 7,
            calendar: calendar
        )

        // Today (Friday Nov 06) is skipped because read today.
        // Remaining: Mon Nov 09, Wed Nov 11
        XCTAssertEqual(plan.count, 2)
        XCTAssertEqual(plan[0].identifier, "daily-reading-reminder-20261109")
        XCTAssertEqual(plan[1].identifier, "daily-reading-reminder-20261111")
        XCTAssertFalse(plan.contains { $0.identifier == "daily-reading-reminder-20261106" })
    }

    func test_reminderWeekday_summaryText_andOrdering() {
        let allDays = ReminderWeekday.all
        XCTAssertEqual(allDays.summaryText(hour: 21, minute: 0), "Her gün 21:00")

        let mwf: ReminderWeekday = [.friday, .monday, .wednesday] // inserted out of order
        // Must be in Turkish week order (Pzt, Çar, Cum)
        XCTAssertEqual(mwf.summaryText(hour: 21, minute: 0), "Pzt, Çar, Cum · 21:00")

        let singleDay: ReminderWeekday = .sunday
        XCTAssertEqual(singleDay.summaryText(hour: 20, minute: 30), "Paz · 20:30")
    }

    func test_plan_emptyWeekdays_fallsBackToEveryDay() {
        let plan = NotificationPlanBuilder.calculateDailyReminderPlan(
            now: baseDate,
            hour: 20,
            minute: 0,
            weekdays: ReminderWeekday(rawValue: 0),
            lastReadDay: nil,
            daysAhead: 7,
            calendar: calendar
        )

        XCTAssertEqual(plan.count, 7)
    }
}
