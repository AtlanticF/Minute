//
//  ContentView.swift
//  Minute
//
//  Created by 宋枚峰 on 2026/5/12.
//

import AppKit
import SwiftUI

private enum MinuteSection: String, CaseIterable, Identifiable {
    case timer
    case settings
    case history

    var id: String { rawValue }

    var title: String {
        switch self {
        case .timer:
            "计时"
        case .settings:
            "配置"
        case .history:
            "统计"
        }
    }

    var systemImage: String {
        switch self {
        case .timer:
            "timer"
        case .settings:
            "slider.horizontal.3"
        case .history:
            "chart.bar"
        }
    }
}

struct ContentView: View {
    @Bindable var store: PomodoroTimerStore
    @State private var selectedSection: MinuteSection = .timer

    var body: some View {
        HStack(spacing: 0) {
            sidebar
                .frame(minWidth: 138, idealWidth: 210, maxWidth: 230)

            Divider()

            detail
                .frame(minWidth: 430)
        }
        .frame(minWidth: 590, idealWidth: 860, minHeight: 560, idealHeight: 620)
        .background(windowBackground)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    Image(systemName: "timer.circle.fill")
                        .font(.system(size: 34, weight: .semibold))
                        .foregroundStyle(.green)
                        .frame(width: 36)

                    Text("Minute")
                        .font(.title2.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }

                Text("\(store.mode.title) · \(store.formattedRemainingTime)")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .padding(.top, 8)

            VStack(spacing: 8) {
                ForEach(MinuteSection.allCases) { section in
                    Button {
                        selectedSection = section
                    } label: {
                        Label(section.title, systemImage: section.systemImage)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(selectedSection == section ? .primary : .secondary)
                    .glassCapsule(active: selectedSection == section)
                }
            }

            Spacer()

            VStack(alignment: .leading, spacing: 6) {
                Text("今日")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("\(store.todayFocusSessions) 次 · \(store.todayFocusMinutes) 分钟")
                    .font(.callout.weight(.medium))
                    .monospacedDigit()
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard(tint: .green.opacity(0.12))
        }
        .padding(18)
    }

    private var detail: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(selectedSection.title)
                        .font(.title.weight(.semibold))
                    Text(detailSubtitle)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if selectedSection == .timer {
                    modeSwitcher
                }
            }

            if let notice = store.completionNotice {
                completionBanner(notice)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }

            switch selectedSection {
            case .timer:
                timerPanel
                    .frame(maxHeight: .infinity)
            case .settings:
                ScrollView {
                    configurationPanel
                        .padding(.bottom, 18)
                }
                .scrollIndicators(.hidden)
            case .history:
                ScrollView {
                    historyPanel
                        .padding(.bottom, 18)
                }
                .scrollIndicators(.hidden)
            }
        }
        .padding(24)
        .animation(.snappy, value: selectedSection)
        .animation(.snappy, value: store.completionNotice)
    }

    private var detailSubtitle: String {
        switch selectedSection {
        case .timer:
            store.isRunning ? "正在计时" : "准备开始下一轮"
        case .settings:
            "调整番茄钟节奏，未运行时会立即应用。"
        case .history:
            "查看今日和累计专注结果。"
        }
    }

    private var modeSwitcher: some View {
        HStack(spacing: 6) {
            ForEach(PomodoroMode.allCases) { mode in
                Button {
                    store.selectMode(mode)
                } label: {
                    Label(mode.title, systemImage: mode.systemImage)
                        .labelStyle(.titleAndIcon)
                        .font(.callout.weight(.medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .foregroundStyle(store.mode == mode ? .primary : .secondary)
                .glassCapsule(active: store.mode == mode)
            }
        }
        .padding(5)
        .glassCard(tint: .green.opacity(0.08))
    }

    private var timerPanel: some View {
        VStack(spacing: 20) {
            GeometryReader { proxy in
                let diameter = min(proxy.size.width, proxy.size.height, 196)

                ZStack {
                    Circle()
                        .stroke(.green.opacity(0.18), lineWidth: 18)

                    Circle()
                        .trim(from: 0, to: store.progress)
                        .stroke(
                            .green,
                            style: StrokeStyle(lineWidth: 18, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))

                    Text(store.formattedRemainingTime)
                        .font(.system(size: 48, weight: .semibold, design: .rounded))
                        .minimumScaleFactor(0.58)
                        .monospacedDigit()
                        .lineLimit(1)
                        .frame(width: diameter - 44)
                }
                .frame(width: diameter, height: diameter)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(minHeight: 190, idealHeight: 220, maxHeight: 240)
            .accessibilityLabel("剩余时间")
            .accessibilityValue(store.formattedRemainingTime)

            HStack(spacing: 12) {
                Button {
                    store.toggleRunning()
                } label: {
                    Label(store.primaryActionTitle, systemImage: store.primaryActionSystemImage)
                        .frame(width: 116)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .keyboardShortcut(.space, modifiers: [])

                Button {
                    store.resetCurrentSession()
                } label: {
                    Label("重置", systemImage: "arrow.counterclockwise")
                        .frame(width: 116)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .disabled(isCurrentSessionAtStart)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .glassCard(tint: .green.opacity(0.08))
    }

    private var configurationPanel: some View {
        VStack(alignment: .leading, spacing: 16) {
            configurationRow(title: "专注", detail: "每轮专注时长", value: $store.focusMinutes, range: 1...180, unit: "分钟")
            configurationRow(title: "短休息", detail: "普通休息时长", value: $store.shortBreakMinutes, range: 1...60, unit: "分钟")
            configurationRow(title: "长休息", detail: "完成多轮后的休息时长", value: $store.longBreakMinutes, range: 1...90, unit: "分钟")
            configurationRow(title: "长休间隔", detail: "多少轮专注后进入长休息", value: $store.longBreakEvery, range: 2...12, unit: "轮")
            soundConfigurationRow
        }
    }

    private var soundConfigurationRow: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("声音提示")
                    .font(.headline)
                Text("计时完成时播放的提示音")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Picker("声音提示", selection: $store.alertSound) {
                ForEach(PomodoroAlertSound.allCases) { sound in
                    Text(sound.title)
                        .tag(sound)
                }
            }
            .labelsHidden()
            .frame(width: 130)

            Button {
                store.previewAlertSound()
            } label: {
                Label("预览", systemImage: "speaker.wave.2")
            }
            .buttonStyle(.bordered)
        }
        .padding(18)
        .glassCard()
    }

    private var historyPanel: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 14) {
                statBlock(title: "今日", sessions: store.todayFocusSessions, minutes: store.todayFocusMinutes)
                statBlock(title: "累计", sessions: store.completedFocusSessions, minutes: store.completedFocusMinutes)
            }

            Divider()

            HStack {
                Label("历史累计保存在本机", systemImage: "internaldrive")
                    .foregroundStyle(.secondary)
                Spacer()
                Button(role: .destructive) {
                    store.resetHistory()
                } label: {
                    Label("清空统计", systemImage: "trash")
                }
                .buttonStyle(.bordered)
                .disabled(store.completedFocusSessions == 0 && store.todayFocusSessions == 0)
            }
        }
        .padding(18)
        .glassCard()
    }

    private var isCurrentSessionAtStart: Bool {
        store.remainingSeconds == store.mode.durationMinutes(
            focus: store.focusMinutes,
            shortBreak: store.shortBreakMinutes,
            longBreak: store.longBreakMinutes
        ) * 60 && !store.isRunning
    }

    private func completionBanner(_ notice: CompletionNotice) -> some View {
        HStack(spacing: 12) {
            Image(systemName: notice.mode == .focus ? "checkmark.circle.fill" : "bell.fill")
                .font(.title2)
                .foregroundStyle(.green)

            VStack(alignment: .leading, spacing: 2) {
                Text(notice.title)
                    .font(.headline)
                Text(notice.message)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                store.dismissCompletionNotice()
            } label: {
                Image(systemName: "xmark")
            }
            .buttonStyle(.borderless)
            .help("关闭")
        }
        .padding(14)
        .glassCard(tint: .green.opacity(0.14))
    }

    private func configurationRow(
        title: String,
        detail: String,
        value: Binding<Int>,
        range: ClosedRange<Int>,
        unit: String
    ) -> some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(detail)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Stepper(value: value, in: range) {
                Text("\(value.wrappedValue) \(unit)")
                    .monospacedDigit()
                    .frame(width: 84, alignment: .trailing)
            }
        }
        .padding(18)
        .glassCard()
    }

    private func statBlock(title: String, sessions: Int, minutes: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.callout)
                .foregroundStyle(.secondary)
            Text("\(sessions) 次")
                .font(.title2.weight(.semibold))
                .monospacedDigit()
            Text("\(minutes) 分钟")
                .font(.callout)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
        .padding(18)
        .frame(width: 160, alignment: .leading)
        .glassCard()
    }

    private var windowBackground: some View {
        LinearGradient(
            colors: [
                Color(nsColor: .windowBackgroundColor),
                Color.green.opacity(0.08),
                Color(nsColor: .controlBackgroundColor)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

struct MenuBarTimerView: View {
    @Environment(\.openWindow) private var openWindow
    @Bindable var store: PomodoroTimerStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(store.mode.title, systemImage: store.mode.systemImage)
                    .font(.headline)
                Spacer()
                Text(store.formattedRemainingTime)
                    .font(.system(.title3, design: .rounded).weight(.semibold))
                    .monospacedDigit()
            }

            if let notice = store.completionNotice {
                Text(notice.title)
                    .font(.callout.weight(.medium))
                    .foregroundStyle(.green)
            }

            ProgressView(value: store.progress)
                .tint(.green)

            HStack {
                Button {
                    store.toggleRunning()
                } label: {
                    Label(store.primaryActionTitle, systemImage: store.primaryActionSystemImage)
                }
                .keyboardShortcut(.space, modifiers: [])

                Button {
                    store.resetCurrentSession()
                } label: {
                    Label("重置", systemImage: "arrow.counterclockwise")
                }
            }

            Divider()

            Picker("模式", selection: Binding(get: {
                store.mode
            }, set: { newMode in
                store.selectMode(newMode)
            })) {
                ForEach(PomodoroMode.allCases) { mode in
                    Label(mode.title, systemImage: mode.systemImage)
                        .tag(mode)
                }
            }
            .pickerStyle(.inline)

            Divider()

            Button {
                openWindow(id: "main")
            } label: {
                Label("打开 Minute", systemImage: "macwindow")
            }

            Button("退出") {
                NSApplication.shared.terminate(nil)
            }
        }
        .padding(14)
        .frame(width: 260)
    }
}

private extension View {
    @ViewBuilder
    func glassCard(tint: Color? = nil) -> some View {
        if #available(macOS 26.0, *) {
            if let tint {
                self.glassEffect(.regular.tint(tint), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                self.glassEffect(.regular, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        } else {
            self
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(.separator.opacity(0.7), lineWidth: 1)
                }
        }
    }

    @ViewBuilder
    func glassCapsule(active: Bool) -> some View {
        if #available(macOS 26.0, *) {
            self.glassEffect(active ? .regular.tint(.green.opacity(0.16)).interactive() : .identity, in: Capsule())
        } else if active {
            self.background(.regularMaterial, in: Capsule())
        } else {
            self
        }
    }
}

#Preview {
    ContentView(store: PomodoroTimerStore())
}
