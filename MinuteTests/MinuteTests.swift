//
//  MinuteTests.swift
//  MinuteTests
//
//  Created by 宋枚峰 on 2026/5/12.
//

import Testing
import Foundation
@testable import Minute

struct MinuteTests {
    @Test func formatsRemainingTime() {
        #expect(PomodoroTimerStore.format(seconds: 0) == "0:00")
        #expect(PomodoroTimerStore.format(seconds: 65) == "1:05")
        #expect(PomodoroTimerStore.format(seconds: 1500) == "25:00")
    }

    @MainActor
    @Test func persistsTimerConfiguration() throws {
        let suiteName = "MinuteTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = PomodoroTimerStore(defaults: defaults)
        store.focusMinutes = 30
        store.shortBreakMinutes = 7
        store.longBreakMinutes = 20
        store.longBreakEvery = 3
        store.alertSound = .ping

        let reloadedStore = PomodoroTimerStore(defaults: defaults)
        #expect(reloadedStore.focusMinutes == 30)
        #expect(reloadedStore.shortBreakMinutes == 7)
        #expect(reloadedStore.longBreakMinutes == 20)
        #expect(reloadedStore.longBreakEvery == 3)
        #expect(reloadedStore.alertSound == .ping)
    }
}
