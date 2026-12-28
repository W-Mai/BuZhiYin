import Combine
import Foundation

/// A stable observable for all menu items using the same source.
final class SensorReading: ObservableObject {
    @Published private(set) var value = 0.1

    fileprivate func update(_ sample: Double?) {
        guard let sample, sample.isFinite else { return }
        let normalized = min(max(sample, 0), 1)
        if normalized != value { value = normalized }
    }
}

final class 🐔🪹 {
    static let shared = 🐔🪹()

    private var readings: [SensorKind: SensorReading] = [:]
    private var sources: [SensorKind: any 📡🐔] = [:]
    private var timer: Timer?

    private init() {}

    subscript(kind: SensorKind) -> SensorReading {
        if let reading = readings[kind] { return reading }
        let reading = SensorReading()
        readings[kind] = reading
        return reading
    }

    /// Keep each active sampler's baseline across slot edits. Drop it on last use.
    func setActive(_ kinds: Set<SensorKind>) {
        assert(Thread.isMainThread)
        for kind in sources.keys where !kinds.contains(kind) {
            sources[kind] = nil
            readings[kind] = nil
        }
        for kind in kinds where sources[kind] == nil {
            sources[kind] = kind.makeSampler()
            sample(kind)
        }

        if kinds.isEmpty {
            timer?.invalidate()
            timer = nil
        } else if timer == nil {
            let interval: TimeInterval = 3
            let clock = Timer(fire: Date(timeIntervalSinceNow: interval), interval: interval, repeats: true) {
                [weak self] _ in
                guard let self else { return }
                for kind in self.sources.keys { self.sample(kind) }
            }
            clock.tolerance = 0.3
            RunLoop.main.add(clock, forMode: .common)
            timer = clock
        }
    }

    private func sample(_ kind: SensorKind) {
        self[kind].update(sources[kind]?.sample())
    }
}
