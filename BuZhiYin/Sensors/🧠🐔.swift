//
//  🧠🐔.swift
//  BuZhiYin
//
//  Migrated from CpuUsage.swift.
//  CPU usage credit VenoMKO: https://stackoverflow.com/a/6795612/1033581
//

import Foundation

final class 🧠🐔: 📡🐔 {
    @Published private(set) var value: Float = 0.1
    
    let displayName = "CPU"
    let id = "cpu"
    let interval: TimeInterval = 3
    
    private var cpuInfo: processor_info_array_t!
    private var prevCpuInfo: processor_info_array_t?
    private var numCpuInfo: mach_msg_type_number_t = 0
    private var numPrevCpuInfo: mach_msg_type_number_t = 0
    private var numCPUs: uint = 0
    private var timer: Timer?
    private let lock = NSLock()
    
    init() {
        let mibKeys: [Int32] = [CTL_HW, HW_NCPU]
        // sysctl Swift usage credit Matt Gallagher: https://github.com/mattgallagher/CwlUtils/blob/master/Sources/CwlUtils/CwlSysctl.swift
        mibKeys.withUnsafeBufferPointer { mib in
            var sizeOfNumCPUs: size_t = MemoryLayout<uint>.size
            let status = sysctl(processor_info_array_t(mutating: mib.baseAddress), 2, &numCPUs, &sizeOfNumCPUs, nil, 0)
            if status != 0 {
                numCPUs = 1
            }
        }
    }
    
    deinit { stop() }
    
    func start() {
        assert(Thread.isMainThread)
        guard timer == nil else { return }
        // block form + weak self: target-based timer retains self, creating a cycle
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }
    
    func stop() {
        assert(Thread.isMainThread)
        timer?.invalidate()
        timer = nil
    }
    
    private func tick() {
        var numCPUsU: natural_t = 0
        let err: kern_return_t = host_processor_info(mach_host_self(), PROCESSOR_CPU_LOAD_INFO, &numCPUsU, &cpuInfo, &numCpuInfo)
        guard err == KERN_SUCCESS else {
            print("🧠🐔 host_processor_info failed")
            return
        }
        
        lock.lock()
        var cusef: Float = 0.0
        for i in 0 ..< Int32(numCPUs) {
            var inUse: Int32
            var total: Int32
            if let prevCpuInfo = prevCpuInfo {
                inUse = cpuInfo[Int(CPU_STATE_MAX * i + CPU_STATE_USER)]
                - prevCpuInfo[Int(CPU_STATE_MAX * i + CPU_STATE_USER)]
                + cpuInfo[Int(CPU_STATE_MAX * i + CPU_STATE_SYSTEM)]
                - prevCpuInfo[Int(CPU_STATE_MAX * i + CPU_STATE_SYSTEM)]
                + cpuInfo[Int(CPU_STATE_MAX * i + CPU_STATE_NICE)]
                - prevCpuInfo[Int(CPU_STATE_MAX * i + CPU_STATE_NICE)]
                total = inUse + (cpuInfo[Int(CPU_STATE_MAX * i + CPU_STATE_IDLE)]
                                 - prevCpuInfo[Int(CPU_STATE_MAX * i + CPU_STATE_IDLE)])
            } else {
                inUse = cpuInfo[Int(CPU_STATE_MAX * i + CPU_STATE_USER)]
                + cpuInfo[Int(CPU_STATE_MAX * i + CPU_STATE_SYSTEM)]
                + cpuInfo[Int(CPU_STATE_MAX * i + CPU_STATE_NICE)]
                total = inUse + cpuInfo[Int(CPU_STATE_MAX * i + CPU_STATE_IDLE)]
            }
            if total > 0 {
                cusef += Float(inUse) / Float(total)
            }
        }
        value = cusef / Float(max(numCPUs, 1))
        lock.unlock()
        
        if let prevCpuInfo = prevCpuInfo {
            // vm_deallocate Swift usage credit rsfinn: https://stackoverflow.com/a/48630296/1033581
            let prevCpuInfoSize: size_t = MemoryLayout<integer_t>.stride * Int(numPrevCpuInfo)
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: prevCpuInfo), vm_size_t(prevCpuInfoSize))
        }
        
        prevCpuInfo = cpuInfo
        numPrevCpuInfo = numCpuInfo
        
        cpuInfo = nil
        numCpuInfo = 0
    }
}
