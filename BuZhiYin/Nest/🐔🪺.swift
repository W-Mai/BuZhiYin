//
//  🐔🪺.swift
//  BuZhiYin
//

import AppKit
import CoreData
import SwiftUI

final class 🐔🪺 {
    static let shared = 🐔🪺()
    
    private var items: [UUID: 🐔🥚Item] = [:]
    private var context: NSManagedObjectContext?
    
    private init() {}
    
    func bootstrap(context: NSManagedObjectContext) {
        assert(Thread.isMainThread)
        self.context = context
        reconcile()
    }
    
    /// Pull current slots from Core Data and create/remove NSStatusItems to match.
    func reconcile() {
        assert(Thread.isMainThread)
        guard let context else { return }
        let req: NSFetchRequest<🐔🥚> = 🐔🥚.fetchRequest()
        req.sortDescriptors = [
            NSSortDescriptor(key: "order", ascending: true),
            NSSortDescriptor(key: "createdAt", ascending: true),
        ]
        let slots = (try? context.fetch(req)) ?? []
        
        let alive = Set(slots.compactMap { $0.id })
        for (id, _) in items where !alive.contains(id) {
            items[id]?.teardown()
            items.removeValue(forKey: id)
        }
        
        for slot in slots {
            guard let sid = slot.id, items[sid] == nil else { continue }
            items[sid] = 🐔🥚Item(slot: slot, context: context, onMenuAddSlot: { [weak self] in
                self?.addSlot()
            }, onMenuRemoveSlot: { [weak self] id in
                self?.confirmAndRemoveSlot(id: id)
            })
        }
    }
    
    @discardableResult
    func addSlot() -> 🐔🥚? {
        assert(Thread.isMainThread)
        guard let context else { return nil }
        let egg = 🐔🥚(context: context)
        egg.id = UUID()
        egg.createdAt = Date()
        egg.playSpeed = 0.5
        egg.autoReverse = true
        egg.speedProportional = true
        egg.order = Int32(items.count)
        _ = PersistenceController.save(context: context)
        reconcile()
        return egg
    }
    
    /// Delete a slot, but keep at least one.
    func removeSlot(id: UUID) {
        assert(Thread.isMainThread)
        guard let context else { return }
        guard items.count > 1 else { return }
        let req: NSFetchRequest<🐔🥚> = 🐔🥚.fetchRequest()
        req.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        if let egg = (try? context.fetch(req))?.first {
            context.delete(egg)
            _ = PersistenceController.save(context: context)
        }
        reconcile()
    }
    
    /// Ask for confirmation then delete. Callers use this instead of removeSlot directly.
    func confirmAndRemoveSlot(id: UUID) {
        assert(Thread.isMainThread)
        guard items.count > 1 else { return }
        let alert = NSAlert()
        alert.messageText = "确定要删除这只🐔吗？"
        alert.informativeText = "删除后需要重新「新增一只」才能回来。"
        alert.alertStyle = .warning
        alert.addButton(withTitle: "删除")
        alert.addButton(withTitle: "取消")
        // make the "Cancel" button the default for safety
        alert.buttons.last?.keyEquivalent = "\r"
        alert.buttons.first?.keyEquivalent = ""
        if alert.runModal() == .alertFirstButtonReturn {
            removeSlot(id: id)
        }
    }
    
    var slotCount: Int { items.count }
}
