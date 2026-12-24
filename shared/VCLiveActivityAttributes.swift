//
//  VCLiveActivityAttributes.swift
//  VoiceClicker v1.6.0 (VCShared module)
//

import ActivityKit
import Foundation

public struct VCLiveActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        /// 0 = Idle, 1 = Countdown, 2 = Running, 3 = Paused
        public var stateCode: Int
        public var phrase: String
        public var statusNote: String
        public var completedCycles: Int
        public var maxCycles: Int
        public var elapsedSeconds: Int
        public var countdownRemaining: Double
        public var nextFireDate: Date?

        public init(
            stateCode: Int,
            phrase: String,
            statusNote: String,
            completedCycles: Int,
            maxCycles: Int,
            elapsedSeconds: Int,
            countdownRemaining: Double,
            nextFireDate: Date?
        ) {
            self.stateCode = stateCode
            self.phrase = phrase
            self.statusNote = statusNote
            self.completedCycles = completedCycles
            self.maxCycles = maxCycles
            self.elapsedSeconds = elapsedSeconds
            self.countdownRemaining = countdownRemaining
            self.nextFireDate = nextFireDate
        }

        public var isRunning: Bool { stateCode == 2 }
        public var isCountdown: Bool { stateCode == 1 }
        public var isPaused: Bool { stateCode == 3 }
        public var isIdle: Bool { stateCode == 0 }
        public var isActiveOrCountdown: Bool { stateCode == 1 || stateCode == 2 }

        public var cycleBadgeText: String {
            if maxCycles > 0 {
                return "\(completedCycles)/\(maxCycles)"
            }
            return "\(completedCycles)轮"
        }

        public var elapsedFormatted: String {
            let mins = max(0, elapsedSeconds) / 60
            let secs = max(0, elapsedSeconds) % 60
            return String(format: "%02d:%02d", mins, secs)
        }
    }

    public var presetName: String

    public init(presetName: String) {
        self.presetName = presetName
    }
}
