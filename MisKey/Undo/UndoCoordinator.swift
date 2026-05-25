import Foundation

struct UndoSnapshot {
    let originalText: String
    let convertedText: String
    let deleteCount: Int
    let originalSourceID: String
    let direction: ConversionDirection
}

@MainActor
final class UndoCoordinator {
    private(set) var snapshot: UndoSnapshot?
    private var timer: Timer?
    private static let timeout: TimeInterval = 8.0

    func save(_ snapshot: UndoSnapshot) {
        self.snapshot = snapshot
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: Self.timeout, repeats: false) { [weak self] _ in
            self?.clear()
        }
    }

    func clear() {
        snapshot = nil
        timer?.invalidate()
        timer = nil
    }

    /// Atomically retrieves and clears the snapshot.
    func consume() -> UndoSnapshot? {
        defer { clear() }
        return snapshot
    }
}
