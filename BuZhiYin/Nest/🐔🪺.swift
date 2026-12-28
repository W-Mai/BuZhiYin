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
        guard let slots = try? context.fetch(req) else { return }
        🐔🪹.shared.setActive(Set(slots.map(\.sensor)))
        
        backfillStablePositionKeys(slots, context: context)
        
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
        
        refreshAccessibility(slots: slots, context: context)
    }
    
    /// Old slots persisted before the bartender-friendly change have no stablePositionKey.
    /// Stamp them in one pass, avoiding collisions if several were created in the same second.
    private func backfillStablePositionKeys(_ slots: [🐔🥚], context: NSManagedObjectContext) {
        let now = Int(Date().timeIntervalSince1970)
        var cursor = now
        var used = Set(slots.compactMap { $0.stablePositionKey })
        var changed = false
        for slot in slots where slot.stablePositionKey == nil {
            while used.contains(String(cursor)) { cursor += 1 }
            let key = String(cursor)
            slot.stablePositionKey = key
            used.insert(key)
            cursor += 1
            changed = true
        }
        if changed { _ = PersistenceController.save(context: context) }
    }
    
    private func refreshAccessibility(slots: [🐔🥚], context: NSManagedObjectContext) {
        for (idx, slot) in slots.enumerated() {
            guard let sid = slot.id, let item = items[sid] else { continue }
            item.refreshAccessibility(index: idx, gifName: Self.gifName(for: slot, context: context))
        }
    }
    
    private static func gifName(for slot: 🐔🥚, context: NSManagedObjectContext) -> String {
        guard let gifId = slot.gifId else { return "未选" }
        let req: NSFetchRequest<ZhiyinEntity> = ZhiyinEntity.fetchRequest()
        req.predicate = NSPredicate(format: "id=%@", gifId)
        req.fetchLimit = 1
        return (try? context.fetch(req))?.first?.name ?? "未选"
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
        egg.stablePositionKey = Self.newStablePositionKey(context: context)
        _ = PersistenceController.save(context: context)
        reconcile()
        return egg
    }
    
    /// Generate a unix-timestamp-based key, skipping any value already taken.
    private static func newStablePositionKey(context: NSManagedObjectContext) -> String {
        let req: NSFetchRequest<🐔🥚> = 🐔🥚.fetchRequest()
        let taken = Set((try? context.fetch(req))?.compactMap { $0.stablePositionKey } ?? [])
        var cursor = Int(Date().timeIntervalSince1970)
        while taken.contains(String(cursor)) { cursor += 1 }
        return String(cursor)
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
