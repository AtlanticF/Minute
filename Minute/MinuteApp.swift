//
//  MinuteApp.swift
//  Minute
//
//  Created by 宋枚峰 on 2026/5/12.
//

import SwiftUI

@main
struct MinuteApp: App {
    @State private var timerStore = PomodoroTimerStore()

    init() {
        NotificationService.shared.requestAuthorization()
    }

    var body: some Scene {
        WindowGroup("Minute", id: "main") {
            ContentView(store: timerStore)
        }
        .defaultSize(width: 860, height: 620)
        .windowResizability(.contentMinSize)

        MenuBarExtra {
            MenuBarTimerView(store: timerStore)
        } label: {
            Label(timerStore.menuBarTitle, systemImage: "timer")
        }
        .menuBarExtraStyle(.window)
    }
}
