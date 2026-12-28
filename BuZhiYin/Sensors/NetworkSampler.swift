import Darwin

struct NetworkSampler: 📡🐔 {
    private typealias Counters = [UInt16: (received: UInt64, sent: UInt64)]
    private var previous: (time: Double, counters: Counters)?

    mutating func sample() -> Double? {
        guard let current = Self.readCounters() else {
            previous = nil
            return nil
        }
        // Darwin's monotonic clock includes sleep. Discard long gaps after wake.
        let now = Double(clock_gettime_nsec_np(CLOCK_MONOTONIC)) / 1_000_000_000
        return update(current, at: now)
    }

    private mutating func update(_ current: Counters, at now: Double) -> Double {
        defer { previous = (now, current) }
        guard let previous else { return 0 }
        let elapsed = now - previous.time
        guard elapsed > 0, elapsed <= 15 else { return 0 }

        var bytes = 0.0
        for (index, new) in current {
            guard let old = previous.counters[index], new.received >= old.received, new.sent >= old.sent else {
                continue
            }
            bytes += Double(new.received - old.received) + Double(new.sent - old.sent)
        }
        // Logarithmic response from 1 KiB/s to a ceiling of 10 MiB/s.
        return min(1, log1p(bytes / elapsed / 1024) / log1p(10_240))
    }

    private static func readCounters() -> Counters? {
        var mib: [Int32] = [CTL_NET, PF_ROUTE, 0, 0, NET_RT_IFLIST2, 0]
        let count = UInt32(mib.count)
        var size = 0
        guard sysctl(&mib, count, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buffer = [UInt8](repeating: 0, count: size)
        guard sysctl(&mib, count, &buffer, &size, nil, 0) == 0 else { return nil }
        return buffer.withUnsafeBytes { raw in
            var result: Counters = [:]
            var offset = 0
            while offset < size {
                // Route messages share a four-byte prefix: length, version, type.
                guard size - offset >= 4 else { return nil }
                let length = Int(raw.loadUnaligned(fromByteOffset: offset, as: UInt16.self))
                guard length >= 4, length <= size - offset else { return nil }
                defer { offset += length }
                guard raw[offset + 3] == RTM_IFINFO2 else { continue }
                guard length >= MemoryLayout<if_msghdr2>.size else { return nil }
                let header = raw.loadUnaligned(fromByteOffset: offset, as: if_msghdr2.self)
                let active = IFF_UP | IFF_RUNNING
                guard header.ifm_flags & active == active else { continue }

                // Count Wi-Fi and Ethernet once, excluding tunnels and loopback.
                var name = [CChar](repeating: 0, count: Int(IF_NAMESIZE))
                guard if_indextoname(UInt32(header.ifm_index), &name) != nil,
                    String(cString: name).hasPrefix("en")
                else { continue }
                result[header.ifm_index] = (header.ifm_data.ifi_ibytes, header.ifm_data.ifi_obytes)
            }
            return result
        }
    }
}
