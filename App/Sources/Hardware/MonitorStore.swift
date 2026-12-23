import Foundation
import SwiftUI
import Combine

struct HistoryPoint: Identifiable {
    let id = UUID()
    let time: Date
    let cpuLoad: Double
    let cpuTemp: Double?
    let gpuUtil: Double?
    let memUsage: Double
    let upBps: Double
    let downBps: Double
}

final class MonitorStore: ObservableObject {
    @Published private(set) var snapshot = SensorSnapshot()
    @Published private(set) var history: [HistoryPoint] = []
    @Published private(set) var processes: [ProcessSample] = []
    let hardware: HardwareInfo
    let reader: SensorReader

    private let processSampler = ProcessSampler()
    private var timer: DispatchSourceTimer?
    private var processTick = 0
    private var interval: TimeInterval = 1.0
    private var maxHistory = 300
    private let queue = DispatchQueue(label: "com.macbutler.arm64.sampling", qos: .utility)

    init() {
        reader = SensorReader()
        hardware = reader.hardware
    }

    func start(interval: TimeInterval = 1.0) {
        self.interval = interval
        maxHistory = max(60, Int(300.0 / max(interval, 0.5)))
        stop()
        let source = DispatchSource.makeTimerSource(queue: queue)
        source.schedule(deadline: .now(), repeating: interval, leeway: .milliseconds(100))
        source.setEventHandler { [weak self] in
            guard let self = self else {
                return
            }
            let snapshot = self.reader.sample()
            DispatchQueue.main.async {
                self.apply(snapshot: snapshot)
            }
        }
        timer = source
        source.resume()
    }

    func stop() {
        timer?.cancel()
        timer = nil
    }

    func updateInterval(_ newInterval: TimeInterval) {
        guard abs(newInterval - interval) > 0.01 else { return }
        start(interval: newInterval)
    }

    func refreshNow() {
        let reader = self.reader
        queue.async { [weak self] in
            let snapshot = reader.sample()
            DispatchQueue.main.async {
                self?.apply(snapshot: snapshot)
            }
        }
    }

    private func apply(snapshot: SensorSnapshot) {
        self.snapshot = snapshot
        processTick += 1
        let point = HistoryPoint(time: snapshot.timestamp,
                                 cpuLoad: snapshot.cpuLoad,
                                 cpuTemp: snapshot.temps.cpuAverage,
                                 gpuUtil: snapshot.gpu?.utilization,
                                 memUsage: snapshot.memory.usage,
                                 upBps: snapshot.net.uploadBps,
                                 downBps: snapshot.net.downloadBps)
        history.append(point)
        if history.count > maxHistory {
            history.removeFirst(history.count - maxHistory)
        }
        if processTick % 2 == 1 {
            let sampler = processSampler
            queue.async { [weak self] in
                let list = sampler.sample(limit: 12)
                DispatchQueue.main.async {
                    self?.processes = list
                }
            }
        }
    }
}
