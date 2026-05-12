//
//  PomodoroTimerStore.swift
//  Minute
//
//  Created by 宋枚峰 on 2026/5/12.
//

import Foundation
import Observation

enum PomodoroMode: String, CaseIterable, Identifiable, Codable {
    case focus
    case shortBreak
    case longBreak

    var id: String { rawValue }

    var title: String {
        switch self {
        case .focus:
            "专注"
        case .shortBreak:
            "短休息"
        case .longBreak:
            "长休息"
        }
    }

    var systemImage: String {
        switch self {
        case .focus:
            "target"
        case .shortBreak:
            "cup.and.saucer"
        case .longBreak:
            "moon"
        }
    }

    func durationMinutes(focus: Int, shortBreak: Int, longBreak: Int) -> Int {
        switch self {
        case .focus:
            focus
        case .shortBreak:
            shortBreak
        case .longBreak:
            longBreak
        }
    }
}

enum PomodoroAlertSound: String, CaseIterable, Identifiable, Codable {
    case glass = "Glass"
    case ping = "Ping"
    case pop = "Pop"
    case purr = "Purr"
    case funk = "Funk"
    case sosumi = "Sosumi"

    var id: String { rawValue }
    var title: String { rawValue }
}

struct CompletionNotice: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let message: String
    let mode: PomodoroMode
}

@MainActor
@Observable
final class PomodoroTimerStore {
    var focusMinutes: Int {
        didSet { updateSetting(\PomodoroTimerStore.focusMinutes, oldValue: oldValue, key: Keys.focusMinutes) }
    }

    var shortBreakMinutes: Int {
        didSet { updateSetting(\PomodoroTimerStore.shortBreakMinutes, oldValue: oldValue, key: Keys.shortBreakMinutes) }
    }

    var longBreakMinutes: Int {
        didSet { updateSetting(\PomodoroTimerStore.longBreakMinutes, oldValue: oldValue, key: Keys.longBreakMinutes) }
    }

    var longBreakEvery: Int {
        didSet { updateSetting(\PomodoroTimerStore.longBreakEvery, oldValue: oldValue, key: Keys.longBreakEvery) }
    }

    var alertSound: PomodoroAlertSound {
        didSet { defaults.set(alertSound.rawValue, forKey: Keys.alertSound) }
    }

    private(set) var mode: PomodoroMode
    private(set) var remainingSeconds: Int
    private(set) var isRunning = false
    private(set) var completedFocusSessions: Int
    private(set) var completedFocusMinutes: Int
    private(set) var todayFocusSessions: Int
    private(set) var todayFocusMinutes: Int
    private(set) var todayKey: String
    private(set) var completionNotice: CompletionNotice?

    private let defaults: UserDefaults
    private var tickerTask: Task<Void, Never>?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        focusMinutes = Self.clamped(defaults.integer(forKey: Keys.focusMinutes), fallback: 25, range: 1...180)
        shortBreakMinutes = Self.clamped(defaults.integer(forKey: Keys.shortBreakMinutes), fallback: 5, range: 1...60)
        longBreakMinutes = Self.clamped(defaults.integer(forKey: Keys.longBreakMinutes), fallback: 15, range: 1...90)
        longBreakEvery = Self.clamped(defaults.integer(forKey: Keys.longBreakEvery), fallback: 4, range: 2...12)
        alertSound = PomodoroAlertSound(rawValue: defaults.string(forKey: Keys.alertSound) ?? "") ?? .glass
        mode = PomodoroMode(rawValue: defaults.string(forKey: Keys.mode) ?? "") ?? .focus
        completedFocusSessions = defaults.integer(forKey: Keys.completedFocusSessions)
        completedFocusMinutes = defaults.integer(forKey: Keys.completedFocusMinutes)
        todayKey = defaults.string(forKey: Keys.todayKey) ?? Self.currentDayKey()
        todayFocusSessions = defaults.integer(forKey: Keys.todayFocusSessions)
        todayFocusMinutes = defaults.integer(forKey: Keys.todayFocusMinutes)
        remainingSeconds = 0

        resetDailyStatsIfNeeded()
        remainingSeconds = durationSeconds(for: mode)
    }

    var progress: Double {
        let totalSeconds = max(durationSeconds(for: mode), 1)
        return 1 - (Double(remainingSeconds) / Double(totalSeconds))
    }

    var formattedRemainingTime: String {
        Self.format(seconds: remainingSeconds)
    }

    var menuBarTitle: String {
        isRunning ? "\(mode.title) \(formattedRemainingTime)" : "番茄钟 \(formattedRemainingTime)"
    }

    var primaryActionTitle: String {
        isRunning ? "暂停" : "开始"
    }

    var primaryActionSystemImage: String {
        isRunning ? "pause.fill" : "play.fill"
    }

    func toggleRunning() {
        isRunning ? pause() : start()
    }

    func start() {
        guard !isRunning else { return }
        completionNotice = nil
        resetDailyStatsIfNeeded()
        isRunning = true
        tickerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { break }
                await self?.tick()
            }
        }
    }

    func pause() {
        isRunning = false
        tickerTask?.cancel()
        tickerTask = nil
    }

    func resetCurrentSession() {
        pause()
        completionNotice = nil
        remainingSeconds = durationSeconds(for: mode)
    }

    func selectMode(_ newMode: PomodoroMode) {
        mode = newMode
        defaults.set(newMode.rawValue, forKey: Keys.mode)
        resetCurrentSession()
    }

    func resetHistory() {
        completedFocusSessions = 0
        completedFocusMinutes = 0
        todayFocusSessions = 0
        todayFocusMinutes = 0
        persistStats()
    }

    func dismissCompletionNotice() {
        completionNotice = nil
    }

    func previewAlertSound() {
        NotificationService.shared.previewAlertSound(named: alertSound.rawValue)
    }

    private func tick() async {
        resetDailyStatsIfNeeded()

        if remainingSeconds > 1 {
            remainingSeconds -= 1
        } else {
            completeCurrentSession()
        }
    }

    private func completeCurrentSession() {
        let finishedMode = mode
        let finishedMinutes = durationMinutes(for: finishedMode)
        let title = "\(finishedMode.title)完成"
        let message = notificationBody(for: finishedMode, minutes: finishedMinutes)

        pause()

        if finishedMode == .focus {
            completedFocusSessions += 1
            completedFocusMinutes += finishedMinutes
            todayFocusSessions += 1
            todayFocusMinutes += finishedMinutes
            persistStats()
        }

        completionNotice = CompletionNotice(title: title, message: message, mode: finishedMode)
        NotificationService.shared.deliverTimerFinishedNotification(
            title: title,
            body: message,
            soundName: alertSound.rawValue
        )
        moveToNextMode(after: finishedMode)
    }

    private func moveToNextMode(after finishedMode: PomodoroMode) {
        switch finishedMode {
        case .focus:
            mode = completedFocusSessions.isMultiple(of: longBreakEvery) ? .longBreak : .shortBreak
        case .shortBreak, .longBreak:
            mode = .focus
        }

        defaults.set(mode.rawValue, forKey: Keys.mode)
        remainingSeconds = durationSeconds(for: mode)
    }

    private func durationMinutes(for mode: PomodoroMode) -> Int {
        mode.durationMinutes(focus: focusMinutes, shortBreak: shortBreakMinutes, longBreak: longBreakMinutes)
    }

    private func durationSeconds(for mode: PomodoroMode) -> Int {
        durationMinutes(for: mode) * 60
    }

    private func notificationBody(for mode: PomodoroMode, minutes: Int) -> String {
        switch mode {
        case .focus:
            "已完成 \(minutes) 分钟专注，可以休息一下。"
        case .shortBreak, .longBreak:
            "休息结束，准备开始下一轮专注。"
        }
    }

    private func updateSetting(_ keyPath: KeyPath<PomodoroTimerStore, Int>, oldValue: Int, key: String) {
        let value = Self.clamped(self[keyPath: keyPath], fallback: oldValue, range: settingRange(for: key))
        defaults.set(value, forKey: key)

        if !isRunning {
            remainingSeconds = durationSeconds(for: mode)
        }
    }

    private func settingRange(for key: String) -> ClosedRange<Int> {
        switch key {
        case Keys.focusMinutes:
            1...180
        case Keys.shortBreakMinutes:
            1...60
        case Keys.longBreakMinutes:
            1...90
        case Keys.longBreakEvery:
            2...12
        default:
            1...180
        }
    }

    private func resetDailyStatsIfNeeded() {
        let currentKey = Self.currentDayKey()
        guard todayKey != currentKey else { return }

        todayKey = currentKey
        todayFocusSessions = 0
        todayFocusMinutes = 0
        persistStats()
    }

    private func persistStats() {
        defaults.set(completedFocusSessions, forKey: Keys.completedFocusSessions)
        defaults.set(completedFocusMinutes, forKey: Keys.completedFocusMinutes)
        defaults.set(todayKey, forKey: Keys.todayKey)
        defaults.set(todayFocusSessions, forKey: Keys.todayFocusSessions)
        defaults.set(todayFocusMinutes, forKey: Keys.todayFocusMinutes)
    }

    private static func clamped(_ value: Int, fallback: Int, range: ClosedRange<Int>) -> Int {
        guard value > 0 else { return fallback }
        return min(max(value, range.lowerBound), range.upperBound)
    }

    private static func currentDayKey(date: Date = .now, calendar: Calendar = .current) -> String {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        return "\(components.year ?? 0)-\(components.month ?? 0)-\(components.day ?? 0)"
    }

    nonisolated static func format(seconds: Int) -> String {
        let minutes = max(seconds, 0) / 60
        let seconds = max(seconds, 0) % 60
        return "\(minutes):" + String(format: "%02d", seconds)
    }
}

private enum Keys {
    static let focusMinutes = "focusMinutes"
    static let shortBreakMinutes = "shortBreakMinutes"
    static let longBreakMinutes = "longBreakMinutes"
    static let longBreakEvery = "longBreakEvery"
    static let alertSound = "alertSound"
    static let mode = "mode"
    static let completedFocusSessions = "completedFocusSessions"
    static let completedFocusMinutes = "completedFocusMinutes"
    static let todayKey = "todayKey"
    static let todayFocusSessions = "todayFocusSessions"
    static let todayFocusMinutes = "todayFocusMinutes"
}
