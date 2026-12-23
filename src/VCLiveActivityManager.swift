//
//  VCLiveActivityManager.swift
//  VoiceClicker v1.5.1
//
//  Objective-C bridge managing iOS 16.2+ / iOS 27 Dynamic Island Live Activities.
//

import ActivityKit
import Foundation
import VCShared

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
    }

    public var isExtensionInstalled: Bool {
        guard let plugInsURL = Bundle.main.builtInPlugInsURL else { return false }
        let extURL = plugInsURL.appendingPathComponent("VoiceClickerWidget.appex")
        return FileManager.default.fileExists(atPath: extURL.path)
    }

    public var isSupported: Bool {
        if #available(iOS 16.2, *) {
            return isExtensionInstalled && ActivityAuthorizationInfo().areActivitiesEnabled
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

        guard isExtensionInstalled else {
            completion?(false, "检测到安装包内的灵动岛扩展（VoiceClickerWidget.appex）在签名安装时被移除了。\n请确认安装的是 VoiceClicker-DynamicIsland.ipa，并在自签工具里关闭「移除扩展 / Remove Plugins」（或改用 SideStore / AltStore / 证书签名安装）。")
            return
        }

        let auth = ActivityAuthorizationInfo()
        guard auth.areActivitiesEnabled else {
            completion?(false, "请在「设置 → 灵动声控 → 实时活动」中开启实时活动权限后重试。")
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
            let msg = "无法启动灵动岛：\(error.localizedDescription)\n（诊断：扩展存在=\(isExtensionInstalled ? "是" : "否")，权限开启=\(auth.areActivitiesEnabled ? "是" : "否")）"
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
