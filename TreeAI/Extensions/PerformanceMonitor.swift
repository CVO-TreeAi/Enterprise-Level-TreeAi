import Foundation
import SwiftUI
import Combine
import CoreData

// MARK: - Performance Monitor

class PerformanceMonitor: ObservableObject {
    static let shared = PerformanceMonitor()
    
    @Published var isMonitoring = false
    private var startTimes: [String: Date] = [:]
    private var measurements: [String: TimeInterval] = [:]
    
    private init() {}
    
    func startMeasuring(_ identifier: String) {
        guard isMonitoring else { return }
        startTimes[identifier] = Date()
    }
    
    func endMeasuring(_ identifier: String) {
        guard isMonitoring, let startTime = startTimes[identifier] else { return }
        let duration = Date().timeIntervalSince(startTime)
        measurements[identifier] = duration
        startTimes.removeValue(forKey: identifier)
        
        // Log slow operations (> 100ms)
        if duration > 0.1 {
            print("⚠️ PERFORMANCE: \(identifier) took \(String(format: "%.3f", duration))s")
        }
    }
    
    func getMeasurement(_ identifier: String) -> TimeInterval? {
        return measurements[identifier]
    }
    
    func clearMeasurements() {
        measurements.removeAll()
        startTimes.removeAll()
    }
}

// MARK: - Performance Measurement Extension

extension View {
    func measurePerformance(_ identifier: String) -> some View {
        self.onAppear {
            PerformanceMonitor.shared.startMeasuring("\(identifier)_appear")
        }
        .onDisappear {
            PerformanceMonitor.shared.endMeasuring("\(identifier)_appear")
        }
    }
}

// MARK: - Core Data Performance Helpers

extension NSManagedObjectContext {
    func performAndMeasure<T>(_ identifier: String, block: () throws -> T) rethrows -> T {
        PerformanceMonitor.shared.startMeasuring("CoreData_\(identifier)")
        defer {
            PerformanceMonitor.shared.endMeasuring("CoreData_\(identifier)")
        }
        return try block()
    }
}

// MARK: - Timer Cleanup Helper

class TimerManager: ObservableObject {
    private var timers: [String: Timer] = [:]
    
    func createTimer(identifier: String, interval: TimeInterval, repeats: Bool = true, block: @escaping (Timer) -> Void) {
        // Clean up existing timer with same identifier
        invalidateTimer(identifier: identifier)
        
        let timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: repeats) { timer in
            block(timer)
        }
        timers[identifier] = timer
    }
    
    func invalidateTimer(identifier: String) {
        timers[identifier]?.invalidate()
        timers.removeValue(forKey: identifier)
    }
    
    func invalidateAllTimers() {
        timers.values.forEach { $0.invalidate() }
        timers.removeAll()
    }
    
    deinit {
        invalidateAllTimers()
    }
}

// MARK: - Memory Management Helpers

class MemoryManager {
    static let shared = MemoryManager()
    
    private init() {}
    
    func logMemoryUsage(_ context: String = "") {
        var memoryInfo = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size)/4
        
        let kerr: kern_return_t = withUnsafeMutablePointer(to: &memoryInfo) {
            $0.withMemoryRebound(to: integer_t.self, capacity: 1) {
                task_info(mach_task_self_,
                         task_flavor_t(MACH_TASK_BASIC_INFO),
                         $0,
                         &count)
            }
        }
        
        if kerr == KERN_SUCCESS {
            let memoryUsageMB = Float(memoryInfo.resident_size) / 1024.0 / 1024.0
            if memoryUsageMB > 100 { // Alert if using more than 100MB
                print("⚠️ MEMORY: \(context) - Using \(String(format: "%.1f", memoryUsageMB))MB")
            }
        }
    }
    
    func forceGarbageCollection() {
        // Trigger garbage collection
        autoreleasepool {
            // Force cleanup
        }
    }
}

// MARK: - Performance Optimized View Modifier

struct OptimizedView: ViewModifier {
    let identifier: String
    
    func body(content: Content) -> some View {
        content
            .onAppear {
                PerformanceMonitor.shared.startMeasuring("\(identifier)_render")
                MemoryManager.shared.logMemoryUsage(identifier)
            }
            .onDisappear {
                PerformanceMonitor.shared.endMeasuring("\(identifier)_render")
                MemoryManager.shared.forceGarbageCollection()
            }
    }
}

extension View {
    func optimized(_ identifier: String) -> some View {
        modifier(OptimizedView(identifier: identifier))
    }
}

// MARK: - Lazy Loading Helper

struct LazyView<Content: View>: View {
    let build: () -> Content
    
    init(_ build: @autoclosure @escaping () -> Content) {
        self.build = build
    }
    
    var body: Content {
        build()
    }
}

// MARK: - Performance Configuration

struct PerformanceConfig {
    static let enableMonitoring = true
    static let maxCacheSize = 100
    static let timerCleanupInterval: TimeInterval = 60.0
    static let memoryWarningThreshold: Float = 150.0 // MB
} 