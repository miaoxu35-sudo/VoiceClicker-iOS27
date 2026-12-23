//
//  VCLiveActivityManager.swift
//  VoiceClicker v1.5.0
//
//  Objective-C bridge managing iOS 16.2+ / iOS 27 Dynamic Island Live Activities
//  and routing LiveActivityIntent button presses back into VCVoiceEngine.
//

import ActivityKit
import Foundation

@objc(VCLiveActivityManager)
@objcMembers
public final class VCLiveActivityManager: NSObject {
    public static let shared = VCLiveActivityManager()

    public var onTogglePauseResume: (() -> Void)?
    public var onStopRequested: (() -> Void)?
    public var onActivityStateChanged: ((Bool) -> Void)?

    private var currentActivityId: String?
    private var lastStateCode: Int = -1
    private var lastCycles: Int = -1
    private var lastPhrase: String = ""
    private var lastUpdateTimestamp: TimeInterval = 0

    private override init() {
        super.init()
        Task { @MainActor in
            VCLiveActivityActionBridge.onTogglePauseResume = { [weak self] in
                self?.onTogglePauseResume?()
            }
            VCLiveActivityActionBridge.onStop = { [weak self] in
                self?.onStopRequested?()
            }
        }
    }

    public var isSupported: Bool {
        if #available(iOS 16.2, *) {
            return ActivityAuthorizationInfo().areActivitiesEnabled
        }
        return false
    }

    public var isActive: Bool {
        if #available(iOS 16.2, *) {
            return !Activity<VCLiveActivityAttributes>.activities.isEmpty
        }
        return false
    }

    @objc(startWithPresetName:stateCode:phrase:statusNote:completedCycles:maxCycles:elapsedSeconds:countdownRemaining:completion:)
    public func start(
        presetName: String,
        stateCode: Int,
        phrase: String,
        statusNote: String,
        completedCycles: Int,
        maxCycles: Int,
        elapsedSeconds: Int,
        countdownRemaining: Double,
        completion: ((Bool, String?) -> Void)?
    ) {
        guard #available(iOS 16.2, *) else {
            completion?(false, "当前系统版本低于 iOS 16.2，不支持灵动岛实时活动。")
            return
        }

        let auth = ActivityAuthorizationInfo()
        guard auth.areActivitiesEnabled else {
            completion?(false, "请在「设置 → 灵动声控 → 实时活动」中打开实时活动权限。")
            return
        }

        let fireDate: Date? = (stateCode == 1 || stateCode == 2) && countdownRemaining > 0.3
            ? Date().addingTimeInterval(countdownRemaining)
            : nil

        let contentState = VCLiveActivityAttributes.ContentState(
            stateCode: stateCode,
            phrase: phrase,
            statusNote: statusNote,
            completedCycles: completedCycles,
            maxCycles: maxCycles,
            elapsedSeconds: elapsedSeconds,
            countdownRemaining: countdownRemaining,
            nextFireDate: fireDate
        )

        // Reuse existing activity if already live
        if let existing = Activity<VCLiveActivityAttributes>.activities.first {
            currentActivityId = existing.id
            lastStateCode = stateCode
            lastCycles = completedCycles
            lastPhrase = phrase
            lastUpdateTimestamp = Date().timeIntervalSince1970
            Task {
                await existing.update(ActivityContent(state: contentState, staleDate: nil))
                await MainActor.run {
                    self.onActivityStateChanged?(true)
                    completion?(true, nil)
                }
            }
            return
        }

        let attributes = VCLiveActivityAttributes(presetName: presetName.isEmpty ? "默认方案" : presetName)
        let content = ActivityContent(state: contentState, staleDate: nil)

        do {
            let activity = try Activity<VCLiveActivityAttributes>.request(
                attributes: attributes,
                content: content,
                pushType: nil
            )
            currentActivityId = activity.id
            lastStateCode = stateCode
            lastCycles = completedCycles
            lastPhrase = phrase
            lastUpdateTimestamp = Date().timeIntervalSince1970
            DispatchQueue.main.async {
                self.onActivityStateChanged?(true)
                completion?(true, nil)
            }
        } catch {
            let msg = "无法启动灵动岛：\(error.localizedDescription)\n（提示：若使用 Sideloadly 免费自签且跳过了扩展，建议改用 SideStore / AltStore 或证书签名安装。）"
            DispatchQueue.main.async {
                self.onActivityStateChanged?(false)
                completion?(false, msg)
            }
        }
    }

    @objc(updateWithStateCode:phrase:statusNote:completedCycles:maxCycles:elapsedSeconds:countdownRemaining:)
    public func update(
        stateCode: Int,
        phrase: String,
        statusNote: String,
        completedCycles: Int,
        maxCycles: Int,
        elapsedSeconds: Int,
        countdownRemaining: Double
    ) {
        guard #available(iOS 16.2, *) else { return }
        let activities = Activity<VCLiveActivityAttributes>.activities
        guard !activities.isEmpty else { return }

        let now = Date().timeIntervalSince1970
        let significantChange = (stateCode != lastStateCode)
            || (completedCycles != lastCycles)
            || (phrase != lastPhrase)

        // Respect ActivityKit update rate budget: update immediately on state/cycle/step change,
        // otherwise throttle routine ticks to at most once every 1.0 second.
        if !significantChange && (now - lastUpdateTimestamp) < 1.0 {
            return
        }

        lastStateCode = stateCode
        lastCycles = completedCycles
        lastPhrase = phrase
        lastUpdateTimestamp = now

        let fireDate: Date? = (stateCode == 1 || stateCode == 2) && countdownRemaining > 0.3
            ? Date().addingTimeInterval(countdownRemaining)
            : nil

        let contentState = VCLiveActivityAttributes.ContentState(
            stateCode: stateCode,
            phrase: phrase,
            statusNote: statusNote,
            completedCycles: completedCycles,
            maxCycles: maxCycles,
            elapsedSeconds: elapsedSeconds,
            countdownRemaining: countdownRemaining,
            nextFireDate: fireDate
        )
        let content = ActivityContent(state: contentState, staleDate: nil)

        Task {
            for act in activities {
                await act.update(content)
            }
        }
    }

    @objc(endWithStatusNote:)
    public func end(statusNote: String) {
        guard #available(iOS 16.2, *) else { return }
        let activities = Activity<VCLiveActivityAttributes>.activities
        guard !activities.isEmpty else {
            DispatchQueue.main.async {
                self.onActivityStateChanged?(false)
            }
            return
        }

        let finalState = VCLiveActivityAttributes.ContentState(
            stateCode: 0,
            phrase: "",
            statusNote: statusNote.isEmpty ? "已停止挂机" : statusNote,
            completedCycles: max(0, lastCycles),
            maxCycles: 0,
            elapsedSeconds: 0,
            countdownRemaining: 0,
            nextFireDate: nil
        )
        let content = ActivityContent(state: finalState, staleDate: nil)
        currentActivityId = nil
        lastStateCode = -1

        Task {
            for act in activities {
                await act.end(content, dismissalPolicy: .immediate)
            }
            await MainActor.run {
                self.onActivityStateChanged?(false)
            }
        }
    }
}
