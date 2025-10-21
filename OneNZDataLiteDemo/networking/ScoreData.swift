//
//  ScoreData.swift
//  OneNZDataLiteDemo
//
//  Created by Smudge on 05/09/2025.
//

import Foundation

struct ScoreData: Codable {
    let entries: [ScoreEntry]
}

struct Score: Codable {
    let warriors: Int
    let titans: Int
}

struct ScoreEntry: Codable {
    let half: Int
    let remainingTimeInHalf: Int
    let score: Score
}
