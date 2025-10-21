//
//  Team.swift
//  OneNZDataLiteDemo
//
//  Created by Smudge on 29/08/2025.
//

enum Team {
    case warriors
    case titans
    
    var logoResName: String {
        switch self {
        case .warriors: return "warriors-logo"
        case .titans: return "titans-logo"
        }
    }
}
