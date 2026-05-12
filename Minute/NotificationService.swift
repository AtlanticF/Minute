//
//  NotificationService.swift
//  Minute
//
//  Created by 宋枚峰 on 2026/5/12.
//

import AppKit
import Foundation
import UserNotifications

final class NotificationService: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationService()

    private let center = UNUserNotificationCenter.current()

    private override init() {
        super.init()
        center.delegate = self
    }

    func requestAuthorization() {
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    func deliverTimerFinishedNotification(title: String, body: String, soundName: String) {
        playLocalAlertFallback(soundName: soundName)

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )

        center.add(request)
    }

    func previewAlertSound(named soundName: String) {
        playLocalAlertFallback(soundName: soundName, requestAttention: false)
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    private func playLocalAlertFallback(soundName: String, requestAttention: Bool = true) {
        if NSSound(named: soundName)?.play() != true {
            NSSound.beep()
        }

        if requestAttention {
            NSApplication.shared.requestUserAttention(.criticalRequest)
        }
    }
}
