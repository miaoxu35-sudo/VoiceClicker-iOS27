//
//  VCLiveActivityIntents.swift
//  VoiceClicker v1.6.4 (VCShared module)
//
//  - VCTogglePauseResumeIntent: openAppWhenRun = false (pause/resume silently inside Dynamic Island without leaving the game)
//  - VCStopClickerIntent: openAppWhenRun = true (stops loop and triggers "关闭语音控制" Apple Shortcut reliably)
//

import AppIntents
import Foundation

@MainActor
public enum VCLiveActivityActionBridge {
    public static var onTogglePauseResume: (() -> Void)?
    public static var onStop: (() -> Void)?
}

public struct VCTogglePauseResumeIntent: LiveActivityIntent {
    public static var title: LocalizedStringResource = "开始或暂停挂机"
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
