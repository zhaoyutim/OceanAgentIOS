//
//  Item.swift
//  OceanAgentIOS
//
//  Created by 赵宇 on 20/3/2026.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
