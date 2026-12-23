//
//  VCLiveActivityIntents.swift
//  VoiceClicker v1.5.0 (Shared between Main App & Widget Extension)
//
//  Conforming to LiveActivityIntent ensures iOS runs perform() directly inside
//  the main VoiceClicker app process in the background (no App Group required).
//

import AppIntents
import Foundation

@MainActor
public enum VCLiveActivityActionBridge {
    public static var onTogglePauseResume: (() -> Void)?
    public static var onStop: (() -> Void)?
}

@available(iOS 17.0, *)
public struct VCTogglePauseResumeIntent: LiveActivityIntent {
    public static var title: LocalizedStringResource = "暂停或继续挂机"
    public static var description = IntentDescription("在灵动岛直接暂停或继续灵动声控循环")
    public static var openAppWhenRun: Bool = false

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        VCLiveActivityActionBridge.onTogglePauseResume?()
        return .result()
    }
}

@available(iOS 17.0, *)
public struct VCStopClickerIntent: LiveActivityIntent {
    public static var title: LocalizedStringResource = "停止挂机并关闭语音控制"
    public static var description = IntentDescription("在灵动岛直接停止挂机并自动关闭系统语音控制")
    public static var openAppWhenRun: Bool = false

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        VCLiveActivityActionBridge.onStop?()
        return .result()
    }
}
