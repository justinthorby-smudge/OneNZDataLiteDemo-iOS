//
//  TimeHelper.swift
//  OneNZDataLiteDemo
//
//  Created by Smudge on 05/09/2025.
//

import Foundation

struct TimeHelper {
    
    // Format seconds into MM:SS format
    static func formatSeconds(_ seconds: Int) -> String {
        let minutes = seconds / 60
        let remainingSeconds = seconds % 60
        return String(format: "%02d:%02d", minutes, remainingSeconds)
    }
}
