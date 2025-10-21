//
//  Connectivity+UI.swift
//  OneNZDataLiteDemo
//
//  Created by Smudge on 05/09/2025.
//

import SwiftUI

extension Connectivity {
    var description: String {
        var state: String
        switch self {
        case .stable:
            state = "Stable"
        case .limited:
            state = "Limited"
        case .none:
            state = "None"
        }
        
        return "Connection: \(state)"
    }
    
    var systemIconName: String {
        switch self {
        case .stable, .limited:
            return "antenna.radiowaves.left.and.right"
        case .none:
            return "antenna.radiowaves.left.and.right.slash"
        }
    }
    
    var iconTintColur: Color {
        switch self {
        case .stable:
            return .green
        case .limited:
            return .limitedNetwork
        case .none:
            return .red
        }
    }
}
