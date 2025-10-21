//
//  Connectivity.swift
//  OneNZDataLiteDemo
//
//  Created by Smudge on 05/09/2025.
//

import Network

enum Connectivity {
    case stable
    case limited
    case none
    
    init(networkPath: NWPath) {
        // Treat connection as None if path is not satisfied
        guard networkPath.status == .satisfied else {
            self = .none
            return
        }
        
        // Connection available, but Ultra Constrained then treat as limited
        guard !networkPath.isUltraConstrained else {
            self = .limited
            return
        }
        
        // Otherwise connection is considered stable
        self = .stable
    }
}
