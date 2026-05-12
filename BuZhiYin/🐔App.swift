//
//  ZhiYinApp.swift
//  BuZhiYin
//
//  Created by 王小劣 on 2023/1/9.
//  Collaborator: W-Mai

import SwiftUI
import LaunchAtLogin

@main
struct 🐔App: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
#if DEBUG
    let persistenceController = PersistenceController.preview
#else
    let persistenceController = PersistenceController.shared
#endif
    
    // SettingsView is hosted through AppDelegate.openSettings() to work around
    // SwiftUI Settings scene not responding in LSUIElement apps on macOS 14+.
    var body: some Scene {
        Settings { EmptyView() }
    }
}

let iconMinWidth = CGFloat(22);

import AppKit
class AppDelegate: NSObject, NSApplicationDelegate {
    var statusBarItem: NSStatusItem?
    private var settingsWindow: NSWindow?
    
#if DEBUG
    let persistenceController = PersistenceController.preview
#else
    let persistenceController = PersistenceController.shared
#endif
    
    @objc func exitApp() {
        NSApplication.shared.terminate(nil)
    }
    
    // SwiftUI `Settings` scene fails to respond in LSUIElement apps on macOS 14+,
    // so roll our own NSWindow hosting SettingsView.
    @objc func openSettings() {
        assert(Thread.isMainThread)
        NSApp.activate(ignoringOtherApps: true)
        
        if let w = settingsWindow {
            w.makeKeyAndOrderFront(nil)
            return
        }
        
        let w = makeSettingsWindow()
        settingsWindow = w
        w.makeKeyAndOrderFront(nil)
    }
    
    private func makeSettingsWindow() -> NSWindow {
        let root = SettingsView()
            .environment(\.managedObjectContext, persistenceController.container.viewContext)
        let host = NSHostingController(rootView: root)
        let w = NSWindow(contentViewController: host)
        w.title = "不只因"
        w.styleMask = [.titled, .closable, .miniaturizable, .fullSizeContentView]
        w.titleVisibility = .hidden
        w.titlebarAppearsTransparent = true
        w.isMovableByWindowBackground = true
        w.isReleasedWhenClosed = false
        // enables the preferences-style tab icons in the titlebar
        w.toolbarStyle = .preference
        // SettingsView's lazy-render gate matches on this exact identifier
        w.identifier = NSUserInterfaceItemIdentifier("com_apple_SwiftUI_Settings_window")
        w.center()
        return w
    }
    
    func applicationDidFinishLaunching(_ aNotification: Notification) {
        let menuItem = NSMenuItem()
        menuItem.title = "退出"
        menuItem.target = self
        menuItem.action = #selector(exitApp)
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "设置", action: #selector(openSettings), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "退出", action: #selector(exitApp), keyEquivalent: ""))
        
        let contentView = 🐔ViewAuto(width: iconMinWidth, height: iconMinWidth).environment(\.managedObjectContext, persistenceController.container.viewContext)
        let mainView = NSHostingView(rootView: contentView)
        mainView.frame = NSRect(x: 0, y: 0, width: iconMinWidth, height: iconMinWidth)
        
        statusBarItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength < iconMinWidth ? iconMinWidth : NSStatusItem.variableLength)
        statusBarItem?.menu = menu
        statusBarItem?.button?.title = " "
        statusBarItem?.button?.addSubview(mainView)
        
        // issue #33: only auto-show settings on first launch; later launches keep quiet
        let defaults = UserDefaults.standard
        let hasLaunchedKey = "HasLaunchedBefore"
        if !defaults.bool(forKey: hasLaunchedKey) {
            defaults.set(true, forKey: hasLaunchedKey)
            openSettings()
        }
    }
}
