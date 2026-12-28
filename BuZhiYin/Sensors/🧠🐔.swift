import Foundation

private let hostPort = mach_host_self()

struct 🧠🐔: 📡🐔 {
    private var previous: host_cpu_load_info?

    mutating func sample() -> Double? {
        var info = host_cpu_load_info()
        let capacity = MemoryLayout.size(ofValue: info) / MemoryLayout<integer_t>.stride
        var count = mach_msg_type_number_t(capacity)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: capacity) {
                host_statistics(hostPort, HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard result == KERN_SUCCESS, count == capacity else { return nil }
        defer { previous = info }
        guard let previous else { return nil }

        // Mach returns wrapping UInt32 counters in user, system, idle, nice order.
        let ticks = info.cpu_ticks
        let last = previous.cpu_ticks
        let busy = Double(ticks.0 &- last.0) + Double(ticks.1 &- last.1) + Double(ticks.3 &- last.3)
        let total = busy + Double(ticks.2 &- last.2)
        return total > 0 ? busy / total : nil
    }
}

struct MemorySampler: 📡🐔 {
    func sample() -> Double? {
        var info = vm_statistics64()
        let capacity = MemoryLayout.size(ofValue: info) / MemoryLayout<integer_t>.stride
        var count = mach_msg_type_number_t(capacity)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: capacity) {
                host_statistics64(hostPort, HOST_VM_INFO64, $0, &count)
            }
        }
        let physical = Double(ProcessInfo.processInfo.physicalMemory)
        guard result == KERN_SUCCESS, count == capacity, physical > 0 else { return nil }

        // Estimate physical usage excluding file-backed and purgeable pages.
        let resident = Double(info.active_count) + Double(info.inactive_count) + Double(info.speculative_count)
        let used =
            resident + Double(info.wire_count) + Double(info.compressor_page_count)
            - Double(info.external_page_count) - Double(info.purgeable_count)
        return used * Double(vm_page_size) / physical
    }
}

struct LoadSampler: 📡🐔 {
    func sample() -> Double? {
        var average = 0.0
        guard getloadavg(&average, 1) == 1 else { return nil }
        return average / Double(max(ProcessInfo.processInfo.activeProcessorCount, 1))
    }
}
