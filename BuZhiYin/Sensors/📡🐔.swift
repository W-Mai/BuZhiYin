import Foundation

/// Each sampler owns its baseline and returns a normalized reading when available.
protocol 📡🐔 {
    mutating func sample() -> Double?
}

enum SensorKind: String, CaseIterable {
    case cpu, memory, load, network

    var title: String {
        switch self {
        case .cpu: return "CPU 占用"
        case .memory: return "内存占用"
        case .load: return "系统负载（1 分钟）"
        case .network: return "网络收发速率"
        }
    }

    func makeSampler() -> any 📡🐔 {
        switch self {
        case .cpu: return 🧠🐔()
        case .memory: return MemorySampler()
        case .load: return LoadSampler()
        case .network: return NetworkSampler()
        }
    }
}

extension 🐔🥚 {
    var sensor: SensorKind {
        get { sensorID.flatMap(SensorKind.init(rawValue:)) ?? .cpu }
        set { sensorID = newValue.rawValue }
    }
}
