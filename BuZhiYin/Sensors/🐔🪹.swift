//
//  🐔🪹.swift
//  BuZhiYin
//

import Foundation

final class 🐔🪹 {
    static let shared = 🐔🪹()
    
    let cpu: 🧠🐔
    
    private init() {
        self.cpu = 🧠🐔()
        self.cpu.start()
    }
}
