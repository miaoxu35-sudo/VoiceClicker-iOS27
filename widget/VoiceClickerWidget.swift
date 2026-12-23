//
//  VoiceClickerWidget.swift
//  VoiceClickerWidget v1.5.0 (iOS 27 Blue & White Dynamic Island + Lock Screen Live Activity)
//

import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

private extension Color {
    static let vcAppleBlue = Color(red: 0.00, green: 0.48, blue: 1.00)
    static let vcSkyBlue = Color(red: 0.30, green: 0.68, blue: 1.00)
    static let vcCoralRed = Color(red: 0.98, green: 0.27, blue: 0.25)
    static let vcAmber = Color(red: 1.00, green: 0.62, blue: 0.04)
    static let vcDeepNavy = Color(red: 0.05, green: 0.14, blue: 0.30)
}

@available(iOS 16.2, *)
struct VCLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: VCLiveActivityAttributes.self) { context in
            // Lock Screen / Notification Center Live Activity Banner (Blue & White frosted aesthetic)
            VCLockScreenBannerView(
                presetName: context.attributes.presetName,
                state: context.state
            )
            .activityBackgroundTint(Color(red: 0.93, green: 0.97, blue: 1.00).opacity(0.92))
            .activitySystemActionForegroundColor(Color.vcAppleBlue)
        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded Dynamic Island (long press)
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
                            Text(context.attributes.presetName)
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
                        Text(context.state.elapsedFormatted)
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundStyle(Color.white.opacity(0.72))
                    }
                    .padding(.trailing, 2)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 10) {
                        HStack(spacing: 6) {
                            Image(systemName: "mic.fill")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Color.vcSkyBlue)
                            Text(context.state.phrase.isEmpty ? "待机中" : "「\(context.state.phrase)」")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(Color.white.opacity(0.92))
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            countdownView(for: context.state, fontSize: 12, textColor: Color.vcSkyBlue)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                        if #available(iOS 17.0, *) {
                            HStack(spacing: 10) {
                                Button(intent: VCTogglePauseResumeIntent()) {
                                    HStack(spacing: 5) {
                                        Image(systemName: context.state.isActiveOrCountdown ? "pause.fill" : "play.fill")
                                            .font(.system(size: 12, weight: .bold))
                                        Text(context.state.isActiveOrCountdown ? "暂停" : "继续")
                                            .font(.system(size: 13, weight: .bold))
                                    }
                                    .foregroundStyle(Color.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 9)
                                    .background(Color.vcAppleBlue, in: Capsule())
                                }
                                .buttonStyle(.plain)

                                Button(intent: VCStopClickerIntent()) {
                                    HStack(spacing: 5) {
                                        Image(systemName: "stop.fill")
                                            .font(.system(size: 12, weight: .bold))
                                        Text("停止关声控")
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
                    }
                    .padding(.top, 4)
                }
            } compactLeading: {
                HStack(spacing: 4) {
                    Image(systemName: statusSymbol(for: context.state))
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(accentColor(for: context.state))
                }
                .padding(.leading, 2)
            } compactTrailing: {
                if context.state.isPaused {
                    Text("暂停")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.vcAmber)
                } else if context.state.isCountdown, let fireDate = context.state.nextFireDate, fireDate > Date().addingTimeInterval(0.4) {
                    Text(timerInterval: Date()...fireDate, countsDown: true)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Color.vcSkyBlue)
                        .frame(maxWidth: 44, alignment: .trailing)
                } else {
                    Text(context.state.cycleBadgeText)
                        .font(.system(size: 12.5, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Color.vcSkyBlue)
                }
            } minimal: {
                Image(systemName: statusSymbol(for: context.state))
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(accentColor(for: context.state))
            }
            .keylineTint(Color.vcAppleBlue)
        }
    }

    private func accentColor(for state: VCLiveActivityAttributes.ContentState) -> Color {
        if state.isPaused { return Color.vcAmber }
        if state.isRunning { return Color.vcSkyBlue }
        if state.isCountdown { return Color.vcAppleBlue }
        return Color.gray
    }

    private func statusSymbol(for state: VCLiveActivityAttributes.ContentState) -> String {
        if state.isPaused { return "pause.circle.fill" }
        if state.isRunning { return "waveform.circle.fill" }
        if state.isCountdown { return "timer" }
        return "checkmark.circle.fill"
    }

    private func statusShortText(for state: VCLiveActivityAttributes.ContentState) -> String {
        if state.isPaused { return "已暂停" }
        if state.isRunning { return "挂机运行中" }
        if state.isCountdown { return "准备切入游戏" }
        return "待机中"
    }

    @ViewBuilder
    private func countdownView(for state: VCLiveActivityAttributes.ContentState, fontSize: CGFloat, textColor: Color) -> some View {
        if state.isActiveOrCountdown, let fireDate = state.nextFireDate, fireDate > Date().addingTimeInterval(0.4) {
            HStack(spacing: 3) {
                Text("下次")
                    .font(.system(size: fontSize - 1, weight: .medium))
                    .foregroundStyle(textColor.opacity(0.8))
                Text(timerInterval: Date()...fireDate, countsDown: true)
                    .font(.system(size: fontSize, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(textColor)
            }
        } else if state.isPaused {
            Text("已暂停")
                .font(.system(size: fontSize, weight: .semibold))
                .foregroundStyle(Color.vcAmber)
        } else {
            Text(state.statusNote)
                .font(.system(size: fontSize - 1, weight: .medium))
                .foregroundStyle(textColor.opacity(0.85))
                .lineLimit(1)
        }
    }
}

@available(iOS 16.2, *)
private struct VCLockScreenBannerView: View {
    let presetName: String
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
                    Text("灵动声控 · \(presetName)")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.vcDeepNavy)
                        .lineLimit(1)
                    Text(state.phrase.isEmpty ? state.statusNote : "口令「\(state.phrase)」 · \(state.statusNote)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.vcDeepNavy.opacity(0.70))
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                VStack(alignment: .trailing, spacing: 2) {
                    Text(state.cycleBadgeText)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Color.vcAppleBlue)
                    Text(state.elapsedFormatted)
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(Color.vcDeepNavy.opacity(0.55))
                }
            }

            if #available(iOS 17.0, *) {
                HStack(spacing: 10) {
                    Button(intent: VCTogglePauseResumeIntent()) {
                        HStack(spacing: 5) {
                            Image(systemName: state.isActiveOrCountdown ? "pause.fill" : "play.fill")
                                .font(.system(size: 12, weight: .bold))
                            Text(state.isActiveOrCountdown ? "暂停挂机" : "继续挂机")
                                .font(.system(size: 13, weight: .bold))
                        }
                        .foregroundStyle(Color.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color.vcAppleBlue, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Button(intent: VCStopClickerIntent()) {
                        HStack(spacing: 5) {
                            Image(systemName: "stop.fill")
                                .font(.system(size: 12, weight: .bold))
                            Text("停止并关声控")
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
        }
        .padding(14)
    }
}

@main
struct VoiceClickerWidgetBundle: WidgetBundle {
    var body: some Widget {
        VCLiveActivityWidget()
    }
}
