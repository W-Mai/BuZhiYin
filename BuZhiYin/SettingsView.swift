//
//  SettingsView.swift
//  BuZhiYin
//
//  Created by W-Mai on 2023/1/15.
//

import SwiftUI
import LaunchAtLogin
import UniformTypeIdentifiers

struct SettingsView: View {
    @AppStorage("ThemeMode") private var themeMode = 0
    
    @Environment(\.managedObjectContext) private var viewContext
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \ZhiyinEntity.name, ascending: true)],
        animation: .easeInOut)
    private var items: FetchedResults<ZhiyinEntity>
    
    @FetchRequest(
        sortDescriptors: [
            NSSortDescriptor(keyPath: \🐔🥚.order, ascending: true),
            NSSortDescriptor(keyPath: \🐔🥚.createdAt, ascending: true),
        ],
        animation: .easeInOut)
    private var slots: FetchedResults<🐔🥚>
    
    @State private var selectedSlotId: UUID?
    @State private var isPresented = false
    @State private var pop = false
    
    private var selectedSlot: 🐔🥚? {
        if let id = selectedSlotId, let hit = slots.first(where: { $0.id == id }) {
            return hit
        }
        return slots.first
    }
    
    private func setCurrentImageSet(_ id: String?) {
        selectedSlot?.gifId = id
        _ = PersistenceController.save(context: viewContext)
        🐔🪺.shared.reconcile()
    }
    
    var body: some View {
        TabView {
            
            // MARK: TAB 1 鸡窝管理
            🐔🪺ManagementView(
                slots: Array(slots),
                selectedSlotId: $selectedSlotId,
                context: viewContext,
                gifItems: Array(items),
                isPresented: isPresented
            )
            .padding()
            .frame(width: 360, height: 480, alignment: .top)
            .tabItem { Label("鸡窝管理", systemImage: "square.grid.2x2") }
            
            // MARK: TAB 2 高只因设置
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 8) {
                    Label("通常", systemImage: "paintbrush").font(.subheadline)
                    Form {
                        LaunchAtLogin.Toggle("开🐔自动太美").toggleStyle(.switch).frame(maxWidth: .infinity)
                        Picker(selection: $themeMode, label: Text("主\t题")) {
                            Text("明亮").tag(0)
                            Text("暗黑").tag(1)
                            Text("跟随系统").tag(2)
                        }
                    }
                }
                .padding()
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke( Color.gray.opacity(0.2), lineWidth: 2)
                )
                
                Form {
                    Label("默认🐔", systemImage: "paintbrush").font(.subheadline)
                    
                    let hasDefault🐔 = PersistenceController.hasDefault🐔(context: viewContext)
                    let labelIcon = hasDefault🐔 ? "trash" : "plus.square"
                    let labelName = hasDefault🐔 ? "删除默认小🐔们！！" : "恢复默认小🐔们！！"
                    let backgroundColor = hasDefault🐔 ? Color.red.brightness(-0.3) : Color.accentColor.brightness(0)
                    
                    Button {
                        if hasDefault🐔 {
                            _ = PersistenceController.cleanWithDefault🐔(context: viewContext)
                        } else {
                            _ = PersistenceController.fillWithDefault🐔(context: viewContext)
                            setCurrentImageSet("EF2FA09B-20C4-4078-84AD-6879DF5D2DC5")
                        }
                        _ = PersistenceController.save(context: viewContext)
                        
                    } label: {
                        HStack {
                            Label(labelName, systemImage: labelIcon)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                        }
                        .padding(8)
                        .background(backgroundColor)
                        .clipShape(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                        )
                    }.buttonStyle(.plain)
                }
                .padding()
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke( Color.gray.opacity(0.2), lineWidth: 2)
                )
                
                Spacer(minLength: 0)
            }
            .padding()
            .frame(width: 360, height: 480, alignment: .top)
            .tabItem { Label("高只因设置", systemImage: "gearshape.2") }
            
            // MARK: TAB 3 关于
            VStack(spacing: 16) {
                VStack {
                    Text("🐔🫵🏻\n🌞🈚️")
                        .font(.system(size: 80)).multilineTextAlignment(.center)
                }
                .onTapGesture {
                    NSWorkspace.shared.open(URL(string:"https://github.com/W-Mai/BuZhiYin")!)
                }
                .frame(maxWidth: .infinity)
                FriendLinksView()
                Spacer(minLength: 0)
            }
            .padding()
            .frame(width: 360, height: 480, alignment: .top)
            .tabItem { Label("关于", systemImage: "info.circle.fill") }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification), perform: { notification in
            guard let window = notification.object as? NSWindow else { return }
            if window.styleMask.contains(.titled) {
                debugPrint("俺出来了！")
                debugPrint(notification)
                debugPrint(window.identifier?.rawValue ?? "")
                if #available(macOS 13, *) {
                    if window.identifier?.rawValue == "com_apple_SwiftUI_Settings_window" {
                        isPresented = true
                    }
                } else {
                    isPresented = true
                }
            }
        })
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.willCloseNotification), perform: { notification in
            guard let window = notification.object as? NSWindow else { return }
            if window.styleMask.contains(.titled) {
                debugPrint("俺回去了！")
                debugPrint(notification)
                debugPrint(window.identifier?.rawValue ?? "")
                if #available(macOS 13, *) {
                    if window.identifier?.rawValue == "com_apple_SwiftUI_Settings_window" {
                        isPresented = false
                    }
                } else {
                    isPresented = true
                }
            }
        })
    }
}

struct FriendLinksView: View {
    var body: some View {
        VStack {
            let frientlinks = friendLinks()
            if frientlinks.count > 0 {
                Text("- 更多推荐 -").frame(maxWidth: .infinity).foregroundColor(.gray)
                ScrollView {
                    ForEach(frientlinks) { frientlink in
                        HStack {
                            Image(frientlink.icon).resizable().frame(width: 50, height: 50).cornerRadius(12, antialiased: true).shadow(color: .gray.opacity(0.1), radius: 2)
                            VStack(alignment: .leading) {
                                Text(frientlink.title)
                                    .font(.title3)
                                    .fontWeight(.semibold)
                                Text(frientlink.desc).font(.subheadline).foregroundColor(.gray)
                            }
                            Spacer()
                            Text("查看").padding().foregroundColor(Color.accentColor)
                        }.frame(maxWidth: .infinity)
                            .padding(8)
                            .background(Color.primary.colorInvert())
                            .cornerRadius(12)
                            .onTapGesture {
                                NSWorkspace.shared.open(frientlink.link)
                            }
                    }
                }
            }
        }.padding([.horizontal])
    }
}

struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView().environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
    }
}

struct 🐔🪺ManagementView: View {
    let slots: [🐔🥚]
    @Binding var selectedSlotId: UUID?
    let context: NSManagedObjectContext
    let gifItems: [ZhiyinEntity]
    let isPresented: Bool
    
    private var activeSlot: 🐔🥚? {
        if let id = selectedSlotId, let hit = slots.first(where: { $0.id == id }) {
            return hit
        }
        return slots.first
    }
    
    var body: some View {
        VStack(spacing: 12) {
            // slot list only shown when there are 2+, to avoid one-row list chrome overhead
            if slots.count > 1 {
                🐔🪺SlotStrip(
                    slots: slots,
                    selectedId: activeSlot?.id,
                    onSelect: { selectedSlotId = $0 },
                    onDelete: { id in
                        🐔🪺.shared.confirmAndRemoveSlot(id: id)
                        if selectedSlotId == id { selectedSlotId = nil }
                    }
                )
            }
            
            if let slot = activeSlot {
                🐔🪺Detail(
                    slot: slot,
                    context: context,
                    gifItems: gifItems,
                    isPresented: isPresented
                )
            } else {
                Text("空").foregroundColor(.secondary).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            
            Button {
                if let egg = 🐔🪺.shared.addSlot() {
                    selectedSlotId = egg.id
                }
            } label: {
                Label("+1只🐔", systemImage: "plus.square.dashed")
                    .frame(maxWidth: .infinity)
                    .padding(8)
            }
            .buttonStyle(.plain)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.4)))
        }
    }
}

/// horizontal strip of slot chips; only rendered when slots.count > 1
struct 🐔🪺SlotStrip: View {
    let slots: [🐔🥚]
    let selectedId: UUID?
    let onSelect: (UUID?) -> Void
    let onDelete: (UUID) -> Void
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 2) {
                ForEach(Array(slots.enumerated()), id: \.element.id) { idx, slot in
                    🐔🪺Chip(
                        slot: slot,
                        index: idx,
                        isSelected: slot.id == selectedId,
                        canDelete: slots.count > 1,
                        onTap: { onSelect(slot.id) },
                        onDelete: { if let id = slot.id { onDelete(id) } }
                    )
                    .transition(.asymmetric(
                        insertion: .scale(scale: 0.3).combined(with: .opacity),
                        removal: .scale(scale: 0.6).combined(with: .opacity)
                    ))
                }
            }
            .padding(.horizontal, 4)
            .animation(.spring(response: 0.35, dampingFraction: 0.7), value: slots.map { $0.id })
        }
        .frame(height: 64)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color.gray.opacity(0.25), lineWidth: 1)
        )
    }
}

struct 🐔🪺Chip: View {
    @ObservedObject var slot: 🐔🥚
    let index: Int
    let isSelected: Bool
    let canDelete: Bool
    let onTap: () -> Void
    let onDelete: () -> Void
    
    @Environment(\.managedObjectContext) private var viewContext
    @State private var hover = false
    
    private var entity: ZhiyinEntity? {
        guard let gifId = slot.gifId else { return nil }
        let req: NSFetchRequest<ZhiyinEntity> = ZhiyinEntity.fetchRequest()
        req.predicate = NSPredicate(format: "id=%@", gifId)
        return (try? viewContext.fetch(req))?.first
    }
    
    // selected chip runs faster so the user sees which one is live
    private var factor: Float { isSelected ? 0.1 : 0.4 }
    
    var body: some View {
        ZStack(alignment: .topTrailing) {
            🐔View(entity: entity, factor: factor)
                .frame(width: 28, height: 28)
                .padding(6)
                .background(isSelected ? Color.accentColor.opacity(0.25) : Color.gray.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10)
                    .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 2))
                .scaleEffect(isSelected ? 1.0 : (hover ? 0.95 : 0.82))
                .animation(.spring(response: 0.28, dampingFraction: 0.6), value: isSelected)
                .animation(.spring(response: 0.25, dampingFraction: 0.7), value: hover)
                .contentShape(Rectangle())
                .onTapGesture(perform: onTap)
            
            // always rendered; toggle via opacity to avoid hover-reentry flicker when
            // cursor crosses between chip and close button
            if canDelete {
                Button(action: onDelete) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundColor(.red)
                        .background(Circle().fill(Color.white).padding(2))
                        .frame(width: 22, height: 22)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .opacity(hover ? 1 : 0)
                .animation(.easeOut(duration: 0.12), value: hover)
                .offset(x: 4, y: -4)
            }
        }
        .frame(width: 52, height: 52)
        .onHover { hover = $0 }
    }
}

struct 🐔🪺Detail: View {
    @ObservedObject var slot: 🐔🥚
    let context: NSManagedObjectContext
    let gifItems: [ZhiyinEntity]
    let isPresented: Bool
    
    @State private var pop = false

    private func setting<Value>(
        _ key: ReferenceWritableKeyPath<🐔🥚, Value>,
        onChange: @escaping () -> Void = {}
    ) -> Binding<Value> {
        Binding(
            get: { slot[keyPath: key] },
            set: { value in
                slot[keyPath: key] = value
                _ = PersistenceController.save(context: context)
                onChange()
            }
        )
    }

    var body: some View {
        VStack(spacing: 10) {
            🥚GifPicker(
                slot: slot,
                items: gifItems,
                context: context,
                pop: $pop,
                isPresented: isPresented
            )

            Form {
                Picker("传感器", selection: setting(\.sensor, onChange: 🐔🪺.shared.reconcile)) {
                    ForEach(SensorKind.allCases, id: \.self) { kind in
                        Text(kind.title).tag(kind)
                    }
                }
                Toggle("自动反转播放", isOn: setting(\.autoReverse)).toggleStyle(.switch)
                Toggle("读数越高，播放越快", isOn: setting(\.speedProportional)).toggleStyle(.switch)
                Slider(value: setting(\.playSpeed)) {
                    Text("只因速")
                }
            }
        }
    }
}

/// GIF library + per-slot picker. Driven by slot.gifId so no outside AppStorage.
struct 🥚GifPicker: View {
    @ObservedObject var slot: 🐔🥚
    let items: [ZhiyinEntity]
    let context: NSManagedObjectContext
    @Binding var pop: Bool
    let isPresented: Bool
    
    private func setGifId(_ id: String?) {
        slot.gifId = id
        _ = PersistenceController.save(context: context)
        // let 🐔🪺 refresh this slot's AX label with the new gif name
        🐔🪺.shared.reconcile()
    }
    
    var body: some View {
        if isPresented {
            ScrollViewReader { scrollView in
                ScrollView(showsIndicators: false) {
                    VStack {
                        ForEach(items) { item in
                            let selected = slot.gifId == item.id?.uuidString
                            let sizeScale: CGFloat = selected ? 1.5 : 1
                            
                            HStack {
                                🐔View(entity: item, factor: selected ? 0.1 : 0.5).frame(
                                    width: 30 * sizeScale,
                                    height: 30 * sizeScale
                                )
                                .cornerRadius(8).animation(.none)
                                Text(item.name!)
                                Spacer()
                                
                                if selected {
                                    EditButtonWithPopover(isPresented: $pop) {
                                        Edit🐔View(item: item)
                                    }
                                }
                            }
                            .padding(4)
                            .background(Color.secondary.colorInvert())
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(selected ? Color.accentColor : Color.clear, lineWidth: 2))
                            .frame(height: 32 * sizeScale)
                            .scaleEffect(selected ? 1 : 0.86)
                            .onTapGesture {
                                setGifId(item.id?.uuidString)
                            }
                            .id(item.id!.uuidString)
                        }
                        .onChange(of: slot.gifId) { newValue in
                            withAnimation {
                                scrollView.scrollTo(newValue, anchor: .center)
                            }
                        }
                        
                        if items.count == 0 {
                            Button {
                                _ = PersistenceController.fillWithDefault🐔(context: context)
                                _ = PersistenceController.save(context: context)
                                setGifId("EF2FA09B-20C4-4078-84AD-6879DF5D2DC5")
                            } label: {
                                Label("添加默认小🐔们！！", systemImage: "plus.square")
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(8)
                                    .background(Color.accentColor)
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }.buttonStyle(.plain)
                            Text("或者")
                        }
                        
                        Button {
                            let newZhiyin = PersistenceController.createDefault🐔(context: context)
                            setGifId(newZhiyin.id?.uuidString)
                            pop = true
                            _ = PersistenceController.save(context: context)
                        } label: {
                            Label("+1种🐔素材", systemImage: "plus.square.dashed")
                                .padding(8)
                                .background(Color.secondary.colorInvert())
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(Color.secondary))
                        }.buttonStyle(.plain)
                    }
                    .padding(10)
                }
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(Color.gray.opacity(0.2), lineWidth: 2)
                    .padding(4))
                .onAppear {
                    withAnimation { scrollView.scrollTo(slot.gifId, anchor: .center) }
                }
            }.animation(.spring(response: 0.2))
        }
    }
}

struct EditButtonWithPopover<Content: View>: View {
    @Binding var isPresented: Bool
    var content: () -> Content
    
    var body: some View {
        Button {
            isPresented = true
        } label: {
            Image(systemName: "square.and.pencil")
                .resizable()
                .foregroundColor(Color.accentColor)
        }.padding(10)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .aspectRatio(1, contentMode: ContentMode.fit)
            .buttonStyle(.plain)
            .popover(isPresented: $isPresented, arrowEdge: Edge.trailing) {
                content()
            }
    }
}

struct Edit🐔View: View {
    @ObservedObject var item: ZhiyinEntity
    
    private var name:  Binding<String> { Binding { return item.name ?? ""   } set: { item.name         = $0 }}
    private var desc:  Binding<String> { Binding { return item.desc ?? ""   } set: { item.desc         = $0 }}
    private var light: Binding<Bool>   { Binding { return item.light_invert } set: { item.light_invert = $0 }}
    private var dark:  Binding<Bool>   { Binding { return item.dark_invert  } set: { item.dark_invert  = $0 }}
    
    @State private var isTargeted:  Bool = false
    @State private var needDeleted: Bool = false
    @State private var isHover:     Bool = false
    
    @Environment(\.managedObjectContext) private var viewContext
    
    var body: some View {
        Form {
            HStack {
                VStack {
                    Button {
                        debugPrint("🐔泥太美！")
                    } label: {
                        🐔View(entity: item, factor: 0.1).animation(.none)
                    }
                    .buttonStyle(.plain)
                    .cornerRadius(24)
                    .padding(8)
                    .background(
                        ZStack {
                            RoundedRectangle(cornerRadius: 32, style: .continuous).stroke(lineWidth: 4)
                        }.foregroundColor(.accentColor)
                    )
                    .frame(width: 128, height: 128)
                    .modifier(GifDropModifier(🐔: item))
                    .onHover { hover in
                        isHover = hover
                    }
                    if isHover {
                        Text("// 仅接受GIF, 拽到👆").font(.subheadline).foregroundColor(Color(hue: 0.5, saturation: 0.39, brightness: 0.3))
                    }
                }.animation(.spring())
                
                VStack {
                    Form {
                        Label(item.id!.uuidString, systemImage: "number.square")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                        Spacer()
                        
                        TextField("名字", text: name)
                        TextField("描述", text: desc)
                        Toggle("亮色反转", isOn: light).toggleStyle(.switch)
                        Toggle("暗色反转", isOn: dark).toggleStyle(.switch)
                    }.padding()
                    HStack {
                        Spacer()
                        Button {
                            needDeleted = true
                        } label: {
                            Label("停止练习😭", systemImage: "trash").foregroundColor(.red)
                        }.popover(isPresented: $needDeleted) {
                            HStack {
                                Button {
                                    viewContext.delete(item)
                                } label: {
                                    Image(systemName: "arrowshape.right.fill")
                                    Label("啊啊啊！再点一下就真的停止练习了啊喂！！", systemImage: "trash").foregroundColor(.red)
                                    Image(systemName: "arrowshape.left.fill")
                                }.padding().buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
        }
        .padding()
        .onDisappear {
            _ = PersistenceController.save(context: viewContext)
        }
    }
}
