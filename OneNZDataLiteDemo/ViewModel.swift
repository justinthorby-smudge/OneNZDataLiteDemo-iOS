//
//  ViewModel.swift
//  OneNZDataLiteDemo
//
//  Created by Smudge on 29/08/2025.
//

import SwiftUI
import Network
import os

extension ContentView {
    
    static let log = Logger(subsystem: "com.smudge.DataLiteDemo", category: "ContentView.ViewModel")
    
    @Observable
    class ViewModel: NetworkPathServiceObserver {
        var connectivity: Connectivity = .stable
        var playingVideo: Bool = false
        var warriorsScore: Int = 0
        var titansScore: Int = 0
        var remainingTimeInHalfFormatted: String {
            if remainingTimeInHalf == 0 && half == 2 {
                return "FINAL"
            }
            else {
                return "H\(half) - \(TimeHelper.formatSeconds(remainingTimeInHalf))"
            }
        }
        
        private var remainingTimeInHalf = 40 * 60 // 40 minutes
        private var half: Int = 1 // Default to first half
        
        func requestScore() async {
            do {
                let scoreEntry = try await ScoreAPI.requestScore()
                
                warriorsScore = scoreEntry.score.warriors
                titansScore = scoreEntry.score.titans
                remainingTimeInHalf = scoreEntry.remainingTimeInHalf
                half = scoreEntry.half
            } catch {
                log.error("Got an error requesting the score and coverage: \(error)")
            }
        }
        
        func networkPathDidUpdate(with path: NWPath) {
            connectivity = .init(networkPath: path)
            
            if connectivity == .limited || connectivity == .none {
                playingVideo = false
            }
        }
    }
}
