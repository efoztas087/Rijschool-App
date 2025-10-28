import Foundation

final class Throttler {
    private var lastFire: Date?
    private let interval: TimeInterval

    init(seconds: TimeInterval) { self.interval = seconds }

    func canFire(now: Date = Date()) -> Bool {
        guard let last = lastFire else { return true }
        return now.timeIntervalSince(last) >= interval
    }

    func markFired(at date: Date = Date()) { lastFire = date }

    func remaining(now: Date = Date()) -> Int {
        guard let last = lastFire else { return 0 }
        let rem = max(0, interval - now.timeIntervalSince(last))
        return Int(ceil(rem))
    }
}
