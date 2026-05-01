//
//  Item.swift
//  倒數節拍助手
//
//  Created by cc.hsien on 2026/5/2.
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
