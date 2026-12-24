//
//  VCLiveActivityManager.swift
//  VoiceClicker v1.6.4
//
//  Event-driven, serialized ActivityKit manager:
//  - Uses native OS-driven sessionStartDate & nextFireDate so timers tick at 60fps
//    without spamming 1-second updates that trigger iOS background rate-limiting.
//  - Serializes Activity.update() calls so cycle increments and state transitions
//    always land in strict order and never get overwritten by stale tasks.
//

import ActivityKit
import AppIntents
import Foundation
import VCShared

@objc(VCLiveActivityManager)
@objcMembers
public final class VCLiveActivityManager: NSObject {
    public static let shared = VCLiveActivityManager()

    public var onStartRequested: (() -> Void)?
    public var onTogglePauseResume: (() -> Void)?
    public var onStopRequested: (() -> Void)?
    public var onActivityStateChanged: ((Bool) -> Void)?

    private var currentActivityId: String?
    private var lastStateCode: Int = -1
    private var lastCycles: Int = -1
    private var lastPhrase: String = ""
    private var lastPresetName: String = ""
    private var lastFireDateTs: TimeInterval = 0

    // Serialized update queue state (accessed on MainActor)
    private var pendingContent: ActivityContent<VCLiveActivityAttributes.ContentState>?
    private var isDrainingUpdates: Bool = false

    private override init() {
        super.init()
        // Keep shared LiveActivityIntent types referenced so the linker never strips them
        _ = VCStartClickerIntent.self
        _ = VCTogglePauseResumeIntent.self
        _ = VCStopClickerIntent.self

        let wireBridge: @MainActor () -> Void = { [weak self] in
            VCLiveActivityActionBridge.onStart = { [weak self] in
                self?.onStartRequested?()
            }
            VCLiveActivityActionBridge.onTogglePauseResume = { [weak self] in
                self?.onTogglePauseResume?()
            }
            VCLiveActivityActionBridge.onStop = { [weak self] in
                self?.onStopRequested?()
            }
        }
        if Thread.isMainThread {
            MainActor.assumeIsolated { wireBridge() }
        } else {
            Task { @MainActor in wireBridge() }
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

    private func cleanPresetTitle(_ raw: String) -> String {
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.isEmpty || t == "未启动" {
            return "默认方案"
        }
        return t
    }

    private func buildContentState(
        presetName: String,
        stateCode: Int,
        phrase: String,
        statusNote: String,
        completedCycles: Int,
        maxCycles: Int,
        elapsedSeconds: Int,
        countdownRemaining: Double
    ) -> (VCLiveActivityAttributes.ContentState, TimeInterval) {
        let now = Date()
        let isActiveOrCountdown = (stateCode == 1 || stateCode == 2)
        let sessionStart: Date? = isActiveOrCountdown
            ? now.addingTimeInterval(-Double(max(0, elapsedSeconds)))
            : nil
        let fireDate: Date? = (isActiveOrCountdown && countdownRemaining > 0.25)
            ? now.addingTimeInterval(countdownRemaining)
            : nil
        let fireTs = fireDate?.timeIntervalSince1970 ?? 0

        let cs = VCLiveActivityAttributes.ContentState(
            stateCode: stateCode,
            presetName: cleanPresetTitle(presetName),
            phrase: phrase,
            statusNote: statusNote,
            completedCycles: completedCycles,
            maxCycles: maxCycles,
            elapsedSeconds: max(0, elapsedSeconds),
            countdownRemaining: max(0, countdownRemaining),
            sessionStartDate: sessionStart,
            nextFireDate: fireDate
        )
        return (cs, fireTs)
    }

    private func enqueueSerializedUpdate(_ content: ActivityContent<VCLiveActivityAttributes.ContentState>) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.pendingContent = content
            guard !self.isDrainingUpdates else { return }
            self.isDrainingUpdates = true
            while let next = self.pendingContent {
                self.pendingContent = nil
                let activities = Activity<VCLiveActivityAttributes>.activities
                for act in activities {
                    await act.update(next)
                }
            }
            self.isDrainingUpdates = false
        }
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

        let title = cleanPresetTitle(presetName)
        let (contentState, fireTs) = buildContentState(
            presetName: title,
            stateCode: stateCode,
            phrase: phrase,
            statusNote: statusNote,
            completedCycles: completedCycles,
            maxCycles: maxCycles,
            elapsedSeconds: elapsedSeconds,
            countdownRemaining: countdownRemaining
        )
        let content = ActivityContent(state: contentState, staleDate: nil)

        lastPresetName = title
        lastStateCode = stateCode
        lastCycles = completedCycles
        lastPhrase = phrase
        lastFireDateTs = fireTs

        if let existing = Activity<VCLiveActivityAttributes>.activities.first {
            currentActivityId = existing.id
            enqueueSerializedUpdate(content)
            DispatchQueue.main.async {
                self.onActivityStateChanged?(true)
                completion?(true, nil)
            }
            return
        }

        let attributes = VCLiveActivityAttributes(presetName: title)
        do {
            let activity = try Activity<VCLiveActivityAttributes>.request(
                attributes: attributes,
                content: content,
                pushType: nil
            )
            currentActivityId = activity.id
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

    @objc(updateWithPresetName:stateCode:phrase:statusNote:completedCycles:maxCycles:elapsedSeconds:countdownRemaining:)
    public func update(
        presetName: String,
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

        let title = cleanPresetTitle(presetName)
        let (contentState, fireTs) = buildContentState(
            presetName: title,
            stateCode: stateCode,
            phrase: phrase,
            statusNote: statusNote,
            completedCycles: completedCycles,
            maxCycles: maxCycles,
            elapsedSeconds: elapsedSeconds,
            countdownRemaining: countdownRemaining
        )

        // Event-driven diffing: strictly 1 Activity.update() per real event (Start/Cycle/Step/Pause/Resume/Stop)
        let fireDateShifted = (fireTs > 0 && lastFireDateTs == 0)
            || (fireTs > 0 && abs(fireTs - lastFireDateTs) > 0.85)

        let changed = (stateCode != lastStateCode)
            || (completedCycles != lastCycles)
            || (phrase != lastPhrase)
            || (title != lastPresetName)
            || fireDateShifted

        guard changed else { return }

        lastPresetName = title
        lastStateCode = stateCode
        lastCycles = completedCycles
        lastPhrase = phrase
        lastFireDateTs = fireTs

        let content = ActivityContent(state: contentState, staleDate: nil)
        enqueueSerializedUpdate(content)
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
            presetName: lastPresetName.isEmpty ? "默认方案" : lastPresetName,
            phrase: "",
            statusNote: statusNote.isEmpty ? "已关闭" : statusNote,
            completedCycles: max(0, lastCycles),
            maxCycles: 0,
            elapsedSeconds: 0,
            countdownRemaining: 0,
            sessionStartDate: nil,
            nextFireDate: nil
        )
        let content = ActivityContent(state: finalState, staleDate: nil)
        currentActivityId = nil
        lastStateCode = -1
        lastCycles = -1
        lastFireDateTs = 0

        Task { @MainActor [weak self] in
            self?.pendingContent = nil
            for act in activities {
                await act.end(content, dismissalPolicy: .immediate)
            }
            self?.onActivityStateChanged?(false)
        }
    }
}
