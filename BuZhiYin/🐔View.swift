//
//  🐔View.swift
//  BuZhiYin
//
//  Created by 王小劣 on 2023/1/10.
//  Collaborator: W-Mai
//

import Combine
import SwiftUI

/*
 0.1       1
 0.2       0.012
 0.012     8
 */

let minInterval: Float = 0.012 // 80FPS

struct AutoInvertImage: View {
    @Environment(\.colorScheme) var currentMode
    @AppStorage("ThemeMode") private var themeMode = 0
    var data: Image
    var light: Bool
    var dark: Bool
    
    var body: some View {
        VStack {
            let mode: ColorScheme = themeMode == 2 ? currentMode : themeMode == 0 ? .light : .dark
            
            if mode == .light && light == false || mode == .dark && dark == false {
                data.resizable()
            } else  {
                data.resizable().colorInvert()
            }
        }
    }
}

struct 🐔View: View {
    let entity: ZhiyinEntity?
    let autoReverse: Bool
    private let timer: Publishers.Autoconnect<Timer.TimerPublisher>

    @State private var direction = 1
    @State private var imageIndex = 0

    init(entity: ZhiyinEntity?, factor: Float, autoReverse: Bool = true) {
        self.entity = entity
        self.autoReverse = autoReverse
        timer = Timer.publish(every: TimeInterval(factor), on: .main, in: .common).autoconnect()
    }

    var body: some View {
        VStack {
            if entity != nil {
                AutoInvertImage(
                    data: Image(entity!.getImage(imageIndex), scale: 1, label: Text("ZhiyinView")),
                    light: entity!.light_invert,
                    dark: entity!.dark_invert
                )
            } else {
                AutoInvertImage(data: Image("ZhiyinDefault"), light: false, dark: true)
            }
        }.onReceive(timer) { _ in
            guard let frame_num = entity?.frame_num else {
                return
            }
            if imageIndex == 0 {
                direction = 1
            }
            if imageIndex >= frame_num - 1 {
                if autoReverse {
                    direction = -1
                } else {
                    direction = 1
                    imageIndex = 0
                }
            }
            
            imageIndex += direction
        }.onChange(of: entity) { _ in
            imageIndex = 0
            direction = 1
        }
    }
}

struct 🐔ViewAuto: View {
    let width: CGFloat
    let height: CGFloat
    @ObservedObject var slot: 🐔🥚

    var body: some View {
        SensorAnimation(slot: slot, reading: 🐔🪹.shared[slot.sensor])
            .frame(width: width, height: height)
    }
}

private struct SensorAnimation: View {
    @ObservedObject var reading: SensorReading
    @FetchRequest private var images: FetchedResults<ZhiyinEntity>
    let playSpeed: Double
    let speedProportional: Bool
    let autoReverse: Bool

    init(slot: 🐔🥚, reading: SensorReading) {
        self.reading = reading
        playSpeed = slot.playSpeed
        speedProportional = slot.speedProportional
        autoReverse = slot.autoReverse
        let request = ZhiyinEntity.fetchRequest()
        request.predicate =
            slot.gifId.flatMap(UUID.init(uuidString:)).map {
                NSPredicate(format: "id == %@", $0 as NSUUID)
            } ?? NSPredicate(value: false)
        request.sortDescriptors = []
        request.fetchLimit = 1
        _images = FetchRequest(fetchRequest: request)
    }

    var body: some View {
        let interval = (speedProportional ? 1.0001 - reading.value : reading.value) / 5 * (1.1 - playSpeed)
        🐔View(entity: images.first, factor: max(Float(interval), minInterval), autoReverse: autoReverse)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        let ctx = PersistenceController.preview.container.viewContext
        let egg = 🐔🥚(context: ctx)
        egg.id = UUID()
        egg.createdAt = Date()
        egg.playSpeed = 0.5
        egg.autoReverse = true
        egg.speedProportional = true
        return 🐔ViewAuto(width: 100, height: 100, slot: egg)
            .environment(\.managedObjectContext, ctx)
    }
}
