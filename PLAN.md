# MisKey — macOS Layout-Mistake Fixer

## Context

You often type a word in the wrong macOS keyboard layout — e.g. `ghbdtn` when Russian was intended (should be `привет`), or `афсуищщл` when English was intended (should be `facebook`). On Windows there's Punto Switcher / Caramba for this; on macOS the situation is thinner. We're building a small native menu-bar app for Apple Silicon that, on a configurable hotkey, takes the selected text (or the last word before the cursor), converts it through a QWERTY ↔ ЙЦУКЕН positional mapping, replaces it in place, and flips the active input source so the next keystrokes go where you meant them. A second press of the hotkey within a short window undoes both.

## Decided behavior

- **Tech**: Swift + SwiftUI, native `.app`, non-sandboxed, distributed outside the App Store.
- **Tray-only**: `LSUIElement = true`. Use SwiftUI `MenuBarExtra` (macOS 13+).
- **Source text**: AX-read selected text if non-empty; otherwise the last word, taken from our own keystroke buffer (not from AX — too unreliable across apps).
- **Direction**: auto-detected from the *currently active* macOS input source (`com.apple.keylayout.US` → convert as if it was meant to be Russian, and vice versa). v1 supports EN ↔ RU only, but the mapping is data-driven so more layouts can be added later.
- **Replace method**: send N backspaces, then a synthetic `CGEvent` with `CGEventKeyboardSetUnicodeString` for the converted string.
- **Layout swap**: after conversion, call `TISSelectInputSource` so subsequent typing lands in the correct layout.
- **Undo**: if hotkey fires again before any other keystroke / focus change / 8-second timeout, revert text and input source.
- **Hotkey**: configurable. Default **⌃⌥⌘\\** (right-Option alone is unsafe — it's used as ⌥-modifier for accents like `⌥+e`).
- **Permissions**: guided first-run flow for Accessibility + Input Monitoring with deep links to System Settings and live re-checking.

## Architecture

Single process. One `AppCoordinator` owns these components:

| Component | Responsibility |
|---|---|
| `PermissionsManager` | Polls `AXIsProcessTrustedWithOptions` + `IOHIDCheckAccess`. Drives first-run UI. |
| `EventTapController` | Owns `CGEventTap` at `.cgSessionEventTap`, `.defaultTap` (can consume). Runs on a dedicated `CFRunLoop` thread. Re-enables on `kCGEventTapDisabledByTimeout`. |
| `HotkeyMatcher` | Pure: `(CGEvent) -> .consume / .passThrough`. Called inside tap callback. |
| `KeystrokeBuffer` | Per-pid 256-char ring buffer of characters from `CGEvent.keyboardGetUnicodeString` (= the gibberish the user actually sees). Reset on focus change, Return/Tab/Esc/arrows, Cmd/Ctrl-modified keys, mouse-down, 5s idle. |
| `InputSourceWatcher` | Observes `kTISNotifySelectedKeyboardInputSourceChanged`; caches current source id. |
| `FocusedAppObserver` | `NSWorkspace.didActivateApplicationNotification` → triggers buffer reset. |
| `TextSourceResolver` | AX read first (system-wide → focused element → `kAXSelectedTextAttribute`); fall back to "last word" from `KeystrokeBuffer`. |
| `Converter` | Pure map over the table loaded from `en_ru.json`. Direction chosen from active source. |
| `Replacer` | N × (backspace keyDown+keyUp) then unicode-string event posted to `.cgAnnotatedSessionEventTap`. Chunk strings >16 chars. ~1.5ms sleep between backspaces for laggy apps. |
| `LayoutSwitcher` | `TISSelectInputSource` between RU and US. |
| `UndoCoordinator` | Snapshot `{originalText, convertedText, sourceID, targetID}`. Cleared by any buffer mutation / focus change / 8s timeout. |
| `SettingsStore` | `@AppStorage` for hotkey, enabled, launch-at-login (`SMAppService.mainApp`). |
| `MenuBarUI` | `MenuBarExtra` with status + Settings + Quit. |

## File layout

```
MisKey.xcodeproj
MisKey/
  App/
    MisKeyApp.swift              @main, MenuBarExtra, Settings scene
    AppCoordinator.swift
  Permissions/
    PermissionsManager.swift
    PermissionsView.swift          first-run + recovery UI
  EventTap/
    EventTapController.swift       CGEventTap lifecycle, runloop thread
    HotkeyMatcher.swift
    KeystrokeBuffer.swift
  InputSource/
    InputSourceWatcher.swift       TIS observation
    LayoutSwitcher.swift
  Conversion/
    Converter.swift
    LayoutMap.swift                loads Resources/layouts/en_ru.json
    Resources/layouts/en_ru.json
  Text/
    TextSourceResolver.swift       AX read
    Replacer.swift                 backspace + unicode post
    AXBridge.swift
  Undo/
    UndoCoordinator.swift
  Settings/
    SettingsStore.swift
    SettingsView.swift
    HotkeyRecorderView.swift
  MenuBar/
    MenuBarContent.swift
  Support/
    LoginItem.swift                SMAppService wrapper
    Logging.swift                  os.Logger
Info.plist                         LSUIElement=true, usage strings
MisKey.entitlements              hardened runtime, NOT sandboxed
```

## Mapping table (`en_ru.json`)

Positional QWERTY ↔ ЙЦУКЕН. Source of truth — load as a bijective dictionary, assert at startup.

```
EN:  ` 1 2 3 4 5 6 7 8 9 0 - =
RU:  ё 1 2 3 4 5 6 7 8 9 0 - =

EN:  q w e r t y u i o p [ ]
RU:  й ц у к е н г ш щ з х ъ

EN:  a s d f g h j k l ; '
RU:  ф ы в а п р о л д ж э

EN:  z x c v b n m , . /
RU:  я ч с м и т ь б ю .

Shifted non-letters:
EN:  ~ @ # $ % ^ & * ( ) _ +   { }   : "   < > ?
RU:  Ё " № ; % : ? * ( ) _ +   Х Ъ   Ж Э   Б Ю ,
```

Uppercase letters are positions, capitalized. Note: `,` and `.` on RU live on different EN keys (`?` and `/` respectively).

## Key API choices

- **Tap level**: `.cgSessionEventTap` (not HID — HID needs more privilege and bypasses other taps). `.defaultTap` so we can return `nil` to swallow the hotkey.
- **Event mask**: `keyDown | keyUp | flagsChanged | leftMouseDown | rightMouseDown`.
- **No `RegisterEventHotKey`** — we already own a tap, do hotkey matching inline. Disallow modifier-only hotkeys in v1.
- **Unicode injection**: post both `keyDown` and `keyUp` with `keyboardSetUnicodeString` (some Chromium apps ignore one-or-the-other). Chunk at 16 chars.
- **Backspace**: virtual keycode `0x33`.
- **TIS**: `import Carbon.HIToolbox`. Read `kTISPropertyInputSourceID` from `TISCopyCurrentKeyboardInputSource()`. Avoid `TISCopyCurrentKeyboardLayoutInputSource` (lies under IMEs).
- **AX selection**: `AXUIElementCreateSystemWide()` → `kAXFocusedUIElementAttribute` → `kAXSelectedTextAttribute`. Always have buffer fallback.
- **IME detection**: if active source id is not `com.apple.keylayout.*`, refuse to convert (the buffer chars aren't 1:1 keystrokes under an IME).
- **Secure input**: check `IsSecureEventInputEnabled()` — if true (password field), no-op and dim menu icon.

## First-run permissions UI

A `Window` scene with two rows (Accessibility, Input Monitoring), each with status pill and "Open System Settings" button. Re-poll every 1.5s while the window is visible.

- AX deep link: `x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility`
- Input Monitoring deep link: `x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent`

Offer a "Quit & Relaunch" button — needed after the first AX grant on some macOS versions.

## Build / sign / distribute

- Xcode project (SwiftPM is awkward for `.app` + Info.plist + entitlements + MenuBarExtra).
- `Info.plist`: `LSUIElement = true`, `NSAccessibilityUsageDescription`, `NSAppleEventsUsageDescription`.
- Hardened runtime, **no sandbox** (sandbox blocks `CGEventTap` and `TIS*`).
- Ad-hoc sign for personal use: `codesign --force --deep --sign - --options runtime MisKey.app`. Skip notarization; first launch needs right-click → Open.
- Launch at login: `SMAppService.mainApp.register()`.

## Verification (manual, on the M1)

End-to-end smoke matrix:

| App | Expected behavior |
|---|---|
| TextEdit | both AX-selection and last-word work; baseline |
| Safari address bar | last-word path (AX selection often empty) |
| Safari web text fields | last-word path |
| VS Code | works with `"editor.accessibilitySupport": "on"`; else last-word |
| Terminal.app | last-word only (AX broken) |
| iTerm2 | works if "Enable AX" turned on |
| Slack | last-word; expect small lag |
| 1Password / password fields | must no-op (secure input detection) |
| Pinyin / IME active | must refuse |

Test cases for each: convert `ghbdtn`→`привет`, convert `афсуищщл`→`facebook`, undo, rapid double-press, focus switch mid-conversion, hotkey in password field, hotkey while no last word exists.

Tests in code: pure-function unit tests for `Converter` (round-trip every char both directions), `KeystrokeBuffer` (reset triggers, last-word extraction), `HotkeyMatcher` (modifier combinations, debounce). Skip XCUITest — the AX/event-tap surface needs real-system verification.

## Risks / gotchas to warn about

- **Right-Option** can't be the default hotkey — it's already the ⌥ modifier (`⌥+e` accents). Configurable, with a safer default (⌃⌥⌘\\).
- **Secure input fields** (passwords, sudo prompts): event tap receives nothing. Detect and silently disable.
- **IMEs** (Pinyin, Kotoeri, Russian Phonetic): buffer ≠ keystrokes. Refuse to convert.
- **Dead-key composition** (`⌥+e` then `e` → `é`): `keyboardGetUnicodeString` returns composed char on the second keypress, empty on first — buffer will be slightly off; accepted limitation.
- **Tap timeout** at ~1s callback work: keep callback work to hotkey-match + buffer-append; dispatch heavy work async.
- **AX cache after grant**: `AXIsProcessTrusted()` may return true but reads still fail until relaunch. Offer "Quit & Relaunch".
- **Synthetic-event-ignoring apps** (some games, full-screen apps): document as unsupported.
- **Autocomplete popups** may not dismiss before backspaces fire — optionally send Esc first (settings toggle).

## Critical files to focus on first

- `EventTap/EventTapController.swift`
- `EventTap/KeystrokeBuffer.swift`
- `Conversion/Converter.swift` + `Resources/layouts/en_ru.json`
- `Text/Replacer.swift`
- `InputSource/LayoutSwitcher.swift`
- `Permissions/PermissionsManager.swift`
