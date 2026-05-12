//
//  🐔🥚Item.swift
//  BuZhiYin
//

import AppKit
import CoreData
import SwiftUI

final class 🐔🥚Item {
    let slotId: UUID
    private var statusItem: NSStatusItem
    private var hostingView: NSView?
    private var removeGate: RemoveGate?
    
    init(slot: 🐔🥚,
         context: NSManagedObjectContext,
         onMenuAddSlot: @escaping () -> Void,
         onMenuRemoveSlot: @escaping (UUID) -> Void) {
        let sid = slot.id ?? UUID()
        self.slotId = sid
        
        let length = NSStatusItem.variableLength < iconMinWidth ? iconMinWidth : NSStatusItem.variableLength
        self.statusItem = NSStatusBar.system.statusItem(withLength: length)
        // readable, stable autosaveName for macOS + third-party menubar managers (Bartender etc.)
        let key = slot.stablePositionKey ?? sid.uuidString
        self.statusItem.autosaveName = "BuZhiYin-Chicken-\(key)"
        
        let menu = NSMenu()
        menu.autoenablesItems = false
        let settingsItem = NSMenuItem(title: "设置", action: #selector(AppDelegate.openSettings), keyEquivalent: "")
        settingsItem.image = Self.menuIcon("gearshape")
        menu.addItem(settingsItem)
        
        let addItem = NSMenuItem(title: "新增一只", action: nil, keyEquivalent: "")
        let addAction = MenuActionTarget { onMenuAddSlot() }
        addItem.target = addAction
        addItem.action = #selector(MenuActionTarget.invoke)
        addItem.representedObject = addAction   // retain
        addItem.image = Self.menuIcon("plus.square.dashed")
        menu.addItem(addItem)
        
        let removeItem = NSMenuItem(title: "删除此只", action: nil, keyEquivalent: "")
        let removeAction = MenuActionTarget { onMenuRemoveSlot(sid) }
        removeItem.target = removeAction
        removeItem.action = #selector(MenuActionTarget.invoke)
        removeItem.representedObject = removeAction
        removeItem.image = Self.menuIcon("trash")
        menu.addItem(removeItem)
        
        let gate = RemoveGate(menuItem: removeItem)
        menu.delegate = gate
        self.removeGate = gate
        
        menu.addItem(.separator())
        let quitItem = NSMenuItem(title: "退出", action: #selector(AppDelegate.exitApp), keyEquivalent: "")
        quitItem.image = Self.menuIcon("power")
        menu.addItem(quitItem)
        
        self.statusItem.menu = menu
        
        let view = 🐔ViewAuto(width: iconMinWidth, height: iconMinWidth, slot: slot)
            .environment(\.managedObjectContext, context)
        let host = NSHostingView(rootView: view)
        host.frame = NSRect(x: 0, y: 0, width: iconMinWidth, height: iconMinWidth)
        self.hostingView = host
        self.statusItem.button?.title = " "
        self.statusItem.button?.addSubview(host)
    }
    
    func teardown() {
        assert(Thread.isMainThread)
        hostingView?.removeFromSuperview()
        hostingView = nil
        NSStatusBar.system.removeStatusItem(statusItem)
    }
    
    /// Update the button's AX label so menubar managers and VoiceOver identify this slot.
    func refreshAccessibility(index: Int, gifName: String) {
        assert(Thread.isMainThread)
        let label = "不只因 · 第\(index + 1)只 · \(gifName)"
        statusItem.button?.setAccessibilityLabel(label)
        statusItem.button?.toolTip = label
    }
    
    private static func menuIcon(_ symbol: String) -> NSImage? {
        let config = NSImage.SymbolConfiguration(pointSize: 13, weight: .regular)
        // template rendering lets the icon tint follow macOS menu foreground (light/dark)
        return NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?
            .withSymbolConfiguration(config)?
            .withTemplate()
    }
}

private extension NSImage {
    func withTemplate() -> NSImage {
        self.isTemplate = true
        return self
    }
}

/// NSMenuItem needs an @objc target; closure-based menu actions need a trampoline.
final class MenuActionTarget: NSObject {
    private let block: () -> Void
    init(_ block: @escaping () -> Void) {
        self.block = block
    }
    @objc func invoke() { block() }
}

/// Gray out "删除此只" when there is only one slot, so the safety rule is visible.
final class RemoveGate: NSObject, NSMenuDelegate {
    private weak var removeItem: NSMenuItem?
    init(menuItem: NSMenuItem) { self.removeItem = menuItem }
    func menuWillOpen(_ menu: NSMenu) {
        removeItem?.isEnabled = 🐔🪺.shared.slotCount > 1
    }
}
