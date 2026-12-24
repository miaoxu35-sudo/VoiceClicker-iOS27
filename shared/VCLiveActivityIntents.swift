//
//  VCLiveActivityIntents.swift
//  VoiceClicker v1.6.0 (VCShared module)
//
//  LiveActivityIntent handlers run directly inside the VoiceClicker main app
//  process in the background without opening/jumping to the app UI.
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
    public static var title: LocalizedStringResource = "停止挂机"
    public static var openAppWhenRun: Bool = false
    public static var isDiscoverable: Bool = false

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        VCLiveActivityActionBridge.onStop?()
        return .result()
    }
}
