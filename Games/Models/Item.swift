//
//  Item.swift
//  test
//
//  Created by Joseph LeMoure on 8/18/26.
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
