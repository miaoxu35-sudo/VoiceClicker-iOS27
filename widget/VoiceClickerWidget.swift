//
//  VoiceClickerWidget.swift
//  VoiceClickerWidget v1.6.4
//  (iOS 27 Landscape Dynamic Island + Native OS Real-Time Timer + LiveActivityIntent)
//

import ActivityKit
import AppIntents
import Foundation
import SwiftUI
import VCShared
import WidgetKit

private extension Color {
    static let vcAppleBlue = Color(red: 0.00, green: 0.48, blue: 1.00)
    static let vcSkyBlue = Color(red: 0.30, green: 0.68, blue: 1.00)
    static let vcCoralRed = Color(red: 0.98, green: 0.27, blue: 0.25)
    static let vcAmber = Color(red: 1.00, green: 0.62, blue: 0.04)
    static let vcDeepNavy = Color(red: 0.05, green: 0.14, blue: 0.30)
}

struct VCLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: VCLiveActivityAttributes.self) { context in
            VCLockScreenBannerView(state: context.state)
                .activityBackgroundTint(Color(red: 0.93, green: 0.97, blue: 1.00).opacity(0.92))
                .activitySystemActionForegroundColor(Color.vcAppleBlue)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 8) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(accentColor(for: context.state).opacity(0.22))
                                .frame(width: 34, height: 34)
                            Image(systemName: statusSymbol(for: context.state))
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(accentColor(for: context.state))
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(context.state.displayTitle)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Color.white)
                                .lineLimit(1)
                            Text(statusShortText(for: context.state))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(accentColor(for: context.state))
                                .lineLimit(1)
                        }
                    }
                    .padding(.leading, 2)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(context.state.cycleBadgeText)
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(Color.vcSkyBlue)
                        elapsedTimeView(for: context.state, color: Color.white.opacity(0.76))
                    }
                    .padding(.trailing, 2)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 10) {
                        HStack(spacing: 6) {
                            Image(systemName: "mic.fill")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Color.vcSkyBlue)
                            Text(context.state.phrase.isEmpty ? "待机中" : context.state.phrase)
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(Color.white.opacity(0.92))
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            countdownView(for: context.state, fontSize: 12, textColor: Color.vcSkyBlue)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                        HStack(spacing: 10) {
                            if context.state.isIdle {
                                Button(intent: VCStartClickerIntent()) {
                                    HStack(spacing: 5) {
                                        Image(systemName: "play.fill")
                                            .font(.system(size: 12, weight: .bold))
                                        Text("开始")
                                            .font(.system(size: 13, weight: .bold))
                                    }
                                    .foregroundStyle(Color.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 9)
                                    .background(Color.vcAppleBlue, in: Capsule())
                                }
                                .buttonStyle(.plain)
                            } else {
                                Button(intent: VCTogglePauseResumeIntent()) {
                                    HStack(spacing: 5) {
                                        Image(systemName: context.state.isActiveOrCountdown ? "pause.fill" : "play.fill")
                                            .font(.system(size: 12, weight: .bold))
                                        Text(primaryButtonTitle(for: context.state))
                                            .font(.system(size: 13, weight: .bold))
                                    }
                                    .foregroundStyle(Color.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 9)
                                    .background(Color.vcAppleBlue, in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }

                            Button(intent: VCStopClickerIntent()) {
                                HStack(spacing: 5) {
                                    Image(systemName: "stop.fill")
                                        .font(.system(size: 12, weight: .bold))
                                    Text("停止")
                                        .font(.system(size: 13, weight: .bold))
                                }
                                .foregroundStyle(Color.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9)
                                .background(Color.vcCoralRed, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 4)
                }
            } compactLeading: {
                Image(systemName: statusSymbol(for: context.state))
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(accentColor(for: context.state))
                    .frame(minWidth: 20, maxWidth: 26, minHeight: 20, maxHeight: 26)
            } compactTrailing: {
                VCCompactTrailingView(state: context.state)
            } minimal: {
                Image(systemName: statusSymbol(for: context.state))
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(accentColor(for: context.state))
                    .frame(minWidth: 20, maxWidth: 26, minHeight: 20, maxHeight: 26)
            }
            .keylineTint(Color.vcAppleBlue)
        }
    }

    private func accentColor(for state: VCLiveActivityAttributes.ContentState) -> Color {
        if state.isPaused { return Color.vcAmber }
        if state.isRunning { return Color.vcSkyBlue }
        if state.isCountdown { return Color.vcAppleBlue }
        return Color.vcSkyBlue
    }

    private func statusSymbol(for state: VCLiveActivityAttributes.ContentState) -> String {
        if state.isPaused { return "pause.circle.fill" }
        if state.isRunning { return "waveform.circle.fill" }
        if state.isCountdown { return "timer" }
        return "play.circle.fill"
    }

    private func statusShortText(for state: VCLiveActivityAttributes.ContentState) -> String {
        if state.isPaused { return "已暂停" }
        if state.isRunning { return "运行中" }
        if state.isCountdown { return "倒计时" }
        return "待机中"
    }

    private func primaryButtonTitle(for state: VCLiveActivityAttributes.ContentState) -> String {
        if state.isActiveOrCountdown { return "暂停" }
        if state.isPaused { return "继续" }
        return "开始"
    }

    @ViewBuilder
    private func elapsedTimeView(for state: VCLiveActivityAttributes.ContentState, color: Color) -> some View {
        if state.isActiveOrCountdown, let startDate = state.sessionStartDate {
            Text(startDate, style: .timer)
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(color)
                .multilineTextAlignment(.trailing)
        } else {
            Text(state.elapsedFormatted)
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(color)
        }
    }

    @ViewBuilder
    private func countdownView(for state: VCLiveActivityAttributes.ContentState, fontSize: CGFloat, textColor: Color) -> some View {
        if state.isActiveOrCountdown, let fireDate = state.nextFireDate, fireDate > Date().addingTimeInterval(0.2) {
            Text(timerInterval: Date()...fireDate, countsDown: true)
                .font(.system(size: fontSize, weight: .bold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(textColor)
        } else if state.isPaused {
            Text("已暂停")
                .font(.system(size: fontSize, weight: .semibold))
                .foregroundStyle(Color.vcAmber)
        } else if state.isRunning {
            Text("触发中")
                .font(.system(size: fontSize - 1, weight: .semibold))
                .foregroundStyle(textColor)
        } else {
            Text("待机")
                .font(.system(size: fontSize - 1, weight: .medium))
                .foregroundStyle(textColor.opacity(0.85))
        }
    }
}

private struct VCLockScreenBannerView: View {
    let state: VCLiveActivityAttributes.ContentState

    var body: some View {
        VStack(spacing: 10) {
            HStack(alignment: .center, spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(Color.vcAppleBlue.opacity(0.14))
                        .frame(width: 36, height: 36)
                    Image(systemName: state.isPaused ? "pause.circle.fill" : "waveform.circle.fill")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(state.isPaused ? Color.vcAmber : Color.vcAppleBlue)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("灵动声控 · \(state.displayTitle)")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.vcDeepNavy)
                        .lineLimit(1)
                    Text(state.phrase.isEmpty ? "待机中" : state.phrase)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.vcDeepNavy.opacity(0.65))
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                VStack(alignment: .trailing, spacing: 2) {
                    Text(state.cycleBadgeText)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Color.vcAppleBlue)
                    if state.isActiveOrCountdown, let startDate = state.sessionStartDate {
                        Text(startDate, style: .timer)
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(Color.vcDeepNavy.opacity(0.55))
                            .multilineTextAlignment(.trailing)
                    } else {
                        Text(state.elapsedFormatted)
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(Color.vcDeepNavy.opacity(0.55))
                    }
                }
            }

            HStack(spacing: 10) {
                if state.isIdle {
                    Button(intent: VCStartClickerIntent()) {
                        HStack(spacing: 5) {
                            Image(systemName: "play.fill")
                                .font(.system(size: 12, weight: .bold))
                            Text("开始")
                                .font(.system(size: 13, weight: .bold))
                        }
                        .foregroundStyle(Color.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color.vcAppleBlue, in: Capsule())
                    }
                    .buttonStyle(.plain)
                } else {
                    Button(intent: VCTogglePauseResumeIntent()) {
                        HStack(spacing: 5) {
                            Image(systemName: state.isActiveOrCountdown ? "pause.fill" : "play.fill")
                                .font(.system(size: 12, weight: .bold))
                            Text(state.isActiveOrCountdown ? "暂停" : "继续")
                                .font(.system(size: 13, weight: .bold))
                        }
                        .foregroundStyle(Color.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color.vcAppleBlue, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                Button(intent: VCStopClickerIntent()) {
                    HStack(spacing: 5) {
                        Image(systemName: "stop.fill")
                            .font(.system(size: 12, weight: .bold))
                        Text("停止")
                            .font(.system(size: 13, weight: .bold))
                    }
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(Color.vcCoralRed, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
    }
}

private struct VCCompactTrailingView: View {
    let state: VCLiveActivityAttributes.ContentState

    var body: some View {
        if #available(iOS 27.0, *) {
            VCLandscapeAdaptiveCompactTrailingView(state: state)
        } else {
            VCStandardCompactTrailingContent(state: state)
        }
    }
}

@available(iOS 27.0, *)
private struct VCLandscapeAdaptiveCompactTrailingView: View {
    @Environment(\.isDynamicIslandLimitedInWidth) private var isLimitedInWidth
    let state: VCLiveActivityAttributes.ContentState

    var body: some View {
        if isLimitedInWidth {
            Group {
                if state.isPaused {
                    Image(systemName: "pause.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Color.vcAmber)
                } else if state.isIdle {
                    Image(systemName: "play.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Color.vcSkyBlue)
                } else {
                    Text("\(state.completedCycles)")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.55)
                        .foregroundStyle(Color.vcSkyBlue)
                }
            }
            .frame(minWidth: 20, maxWidth: 26, minHeight: 20, maxHeight: 26)
        } else {
            VCStandardCompactTrailingContent(state: state)
        }
    }
}

private struct VCStandardCompactTrailingContent: View {
    let state: VCLiveActivityAttributes.ContentState

    var body: some View {
        if state.isPaused {
            Text("暂停")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Color.vcAmber)
        } else if state.isIdle {
            Text("待机")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Color.vcSkyBlue)
        } else if state.isCountdown, let fireDate = state.nextFireDate, fireDate > Date().addingTimeInterval(0.25) {
            Text(timerInterval: Date()...fireDate, countsDown: true)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Color.vcSkyBlue)
                .frame(maxWidth: 44, alignment: .trailing)
        } else {
            Text(state.cycleBadgeText)
                .font(.system(size: 12.5, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Color.vcSkyBlue)
        }
    }
}

@main
struct VoiceClickerWidgetBundle: WidgetBundle {
    var body: some Widget {
        VCLiveActivityWidget()
    }
}
