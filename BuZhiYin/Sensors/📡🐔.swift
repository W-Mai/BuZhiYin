//
//  📡🐔.swift
//  BuZhiYin
//

import Foundation

protocol 📡🐔: ObservableObject {
    var value: Float { get }
    var displayName: String { get }
    var id: String { get }
    var interval: TimeInterval { get }
    
    func start()
    func stop()
}
