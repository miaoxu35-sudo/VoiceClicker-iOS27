//
//  VCLiveActivityManager.swift
//  VoiceClicker v1.6.0
//

import ActivityKit
import AppIntents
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
        // Keep shared LiveActivityIntent types referenced so the linker never strips them
        _ = VCTogglePauseResumeIntent.self
        _ = VCStopClickerIntent.self

        Task { @MainActor [weak self] in
            VCLiveActivityActionBridge.onTogglePauseResume = { [weak self] in
                self?.onTogglePauseResume?()
            }
            VCLiveActivityActionBridge.onStop = { [weak self] in
                self?.onStopRequested?()
            }
        }
    }

    public var isExtensionInstalled: Bool {
        guard let plugInsURL = Bundle.main.builtInPlugInsURL else { return false }
        let extURL = plugInsURL.appendingPathComponent("VoiceClickerWidget.appex")
        return FileManager.default.fileExists(atPath: extURL.path)
    }

    public var isSupported: Bool {
        return isExtensionInstalled && ActivityAuthorizationInfo().areActivitiesEnabled
    }

    public var isActive: Bool {
        return !Activity<VCLiveActivityAttributes>.activities.isEmpty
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
        guard isExtensionInstalled else {
            completion?(false, "灵动岛扩展（VoiceClickerWidget.appex）缺失，请在签名工具中保留扩展后重装。")
            return
        }

        let auth = ActivityAuthorizationInfo()
        guard auth.areActivitiesEnabled else {
            completion?(false, "请在「设置 → 灵动声控 → 实时活动」中打开权限。")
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
            let msg = "无法开启灵动岛：\(error.localizedDescription)"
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
            statusNote: statusNote.isEmpty ? "已关闭" : statusNote,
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
