//
//  ScoreAPI.swift
//  OneNZDataLiteDemo
//
//  Created by Smudge on 29/08/2025.
//

import Foundation
import os

var scoreIndex = 0 // Using a global property for now to allow us proceed through the game state on each run of the app

struct ScoreAPI {
    
    private static let log = Logger(subsystem: "com.smudge.DataLiteDemo", category: "ScoreAPI")
    private static let url = "https://assets.smudge.com/warriors-score.json"
    
    enum Error: Swift.Error {
        case APIError
    }
    
    static func requestScore() async throws -> ScoreEntry {
        guard let url = URL(string: Self.url) else {
            Self.log.error("Bad URL \(Self.url)")
            throw URLError(.badURL)
        }

        // Request the content
        // let (jsonData, httpResponse) = try await NetworkHTTPClient.shared.get(url: url, timeout: 30) // Use Network framework implementation
        let (jsonData, httpResponse) = try await NetworkURLSessionHTTPClient.get(from: url, timeout: 30) // Use URLSession implementation
        
        Self.log.debug("Received \(jsonData.count) bytes, HTTP \(httpResponse.statusCode)")

        guard 200..<300 ~= httpResponse.statusCode else {
            Self.log.error("HTTP error status: \(httpResponse.statusCode)")
            throw URLError(.badServerResponse)
        }
        
        // Debug: Print raw JSON string
        if let jsonString = String(data: jsonData, encoding: .utf8) {
            Self.log.debug("Received JSON: \(jsonString)")
        }
        
        let decoder = JSONDecoder()
        do {
            let scoreEntries = try decoder.decode([ScoreEntry].self, from: jsonData)
            Self.log.debug("Parsed score entries: \(scoreEntries)")
            
            var nextScoreIndex = scoreIndex
            
            if nextScoreIndex < scoreEntries.count {
                // Reset the index back to the start
                scoreIndex += 1
            }
            else {
                // Don't go past the end of the game, reset to the final score
                nextScoreIndex = scoreEntries.count - 1
            }
            
            return scoreEntries[nextScoreIndex]
        } catch {
            Self.log.error("Errror parsing score JSON: \(error)")
            throw error
        }
    }
}


