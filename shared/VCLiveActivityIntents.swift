//
//  VCLiveActivityIntents.swift
//  VoiceClicker v1.6.5 (VCShared module)
//
//  - VCStartClickerIntent: openAppWhenRun = true (starts loop from Idle and reliably triggers "开启语音控制" Apple Shortcut)
//  - VCTogglePauseResumeIntent: openAppWhenRun = false (pause/resume silently inside Dynamic Island without leaving game or touching Shortcuts)
//  - VCStopClickerIntent: openAppWhenRun = true (stops loop and reliably triggers "关闭语音控制" Apple Shortcut)
//

import AppIntents
import Foundation

@MainActor
public enum VCLiveActivityActionBridge {
    public static var onStart: (() -> Void)?
    public static var onTogglePauseResume: (() -> Void)?
    public static var onStop: (() -> Void)?
}

public struct VCStartClickerIntent: LiveActivityIntent {
    public static var title: LocalizedStringResource = "开始挂机并开启语音控制"
    public static var openAppWhenRun: Bool = true
    public static var isDiscoverable: Bool = false

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        VCLiveActivityActionBridge.onStart?()
        return .result()
    }
}

public struct VCTogglePauseResumeIntent: LiveActivityIntent {
    public static var title: LocalizedStringResource = "暂停或继续挂机"
    public static var openAppWhenRun: Bool = false
    public static var isDiscoverable: Bool = false

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        VCLiveActivityActionBridge.onTogglePauseResume?()
        return .result()
    }
}

public struct VCStopClickerIntent: LiveActivityIntent {
    public static var title: LocalizedStringResource = "停止挂机并关闭语音控制"
    public static var openAppWhenRun: Bool = true
    public static var isDiscoverable: Bool = false

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        VCLiveActivityActionBridge.onStop?()
        return .result()
    }
}
