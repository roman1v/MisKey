import Carbon.HIToolbox
import Combine
import CoreGraphics
import Foundation
import SwiftUI

@MainActor
final class AppCoordinator: ObservableObject {
    let permissions = PermissionsManager()
    let store = SettingsStore()

    private let buffer = KeystrokeBuffer()
    private let hotkey = HotkeyMatcher()
    private lazy var tapController = EventTapController(buffer: buffer, hotkey: hotkey)
    private let inputWatcher = InputSourceWatcher()
    private let switcher = LayoutSwitcher()
    private let undo = UndoCoordinator()
    private var converter: Converter?

    private var pendingUndo = false  // cleared by any keyDown after a conversion
    private var cancellables = Set<AnyCancellable>()

    init() {
        start()
    }

    private func start() {
        loadConverter()
        inputWatcher.start()
        tapController.delegate = self
        permissions.startPolling()

        // Keep the matcher's trigger key in sync with settings. @AppStorage writes
        // to UserDefaults, which posts didChangeNotification on every change.
        hotkey.triggerKeyCode = store.hotkeyKeyCode
        NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self else { return }
                self.hotkey.triggerKeyCode = self.store.hotkeyKeyCode
            }
            .store(in: &cancellables)

        // Start tap as soon as AX permission is available.
        if permissions.allGranted {
            tapController.start()
        } else {
            // Poll until permissions arrive.
            Task { await waitForPermissionsAndStart() }
        }
    }

    private func loadConverter() {
        do {
            converter = Converter(map: try LayoutMap.load())
        } catch {
            log.error("Failed to load layout map: \(error)")
        }
    }

    private func waitForPermissionsAndStart() async {
        while !permissions.allGranted {
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            permissions.refresh()
        }
        tapController.start()
    }
}

// MARK: - EventTapDelegate

extension AppCoordinator: EventTapDelegate {
    nonisolated func hotkeyFired() {
        Task { @MainActor in handleHotkey() }
    }

    private func handleHotkey() {
        guard store.enabled else { return }

        // Undo path: a prior conversion is waiting.
        if pendingUndo, let snap = undo.consume() {
            pendingUndo = false
            Replacer.replace(deleteCount: snap.convertedText.count, with: snap.originalText)
            if snap.direction == .enToRu {
                switcher.switchToEnglish()
            } else {
                switcher.switchToRussian()
            }
            return
        }

        // Guard: IME active or secure input.
        guard !inputWatcher.isIME else { return }
        guard !IsSecureEventInputEnabled() else { return }
        guard let conv = converter else { return }

        // Resolve source text.
        guard let source = TextSourceResolver.resolve(buffer: buffer) else { return }
        guard let (converted, direction) = conv.autoConvert(source.text) else { return }

        // Replace.
        let originalSourceID = inputWatcher.currentSourceID
        Replacer.replace(deleteCount: source.deleteCount, with: converted)

        // Switch layout.
        switch direction {
        case .enToRu: switcher.switchToRussian()
        case .ruToEn: switcher.switchToEnglish()
        }

        // Save undo snapshot.
        undo.save(UndoSnapshot(
            originalText: source.text,
            convertedText: converted,
            deleteCount: converted.count,
            originalSourceID: originalSourceID,
            direction: direction
        ))
        pendingUndo = true

        // Any subsequent keyDown (routed here via the NotifyKeyDown call in
        // EventTapController) will clear pendingUndo — see notifyKeyDown().
    }

    nonisolated func nonHotkeyKeyDown() {
        Task { @MainActor in
            if pendingUndo {
                pendingUndo = false
                undo.clear()
            }
        }
    }
}
