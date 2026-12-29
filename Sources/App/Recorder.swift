import AppKit
import RemoteCore
import SwiftUI

struct ShortcutRecorder: NSViewRepresentable {
    let shortcut: Shortcut
    let language: AppLanguage
    var lit = false
    let onChange: (Shortcut) -> Bool
    let onRecording: (Bool) -> Void

    func makeNSView(context: Context) -> RecorderButton {
        let button = RecorderButton(frame: .zero)
        button.isBordered = false
        button.focusRingType = .exterior
        button.target = button
        button.action = #selector(RecorderButton.toggleRecording)
        button.setContentHuggingPriority(.defaultLow, for: .horizontal)
        return button
    }

    func updateNSView(_ button: RecorderButton, context: Context) {
        button.config = self
        button.isEnabled = context.environment.isEnabled
        if !button.isEnabled { button.stop() }
        button.updateLabel()
    }

    static func dismantleNSView(_ button: RecorderButton, coordinator: ()) { button.stop() }

    final class RecorderButton: NSButton {
        var config: ShortcutRecorder?
        private var monitor: Any?
        private var candidate: UInt16?
        private var fnHeld = false
        private var pendingFn: DispatchWorkItem?
        private enum Issue { case fnOnly, missingModifier, conflict, tapFnAgain }
        private var issue: Issue?
        override var acceptsFirstResponder: Bool { true }
        override var intrinsicContentSize: NSSize { NSSize(width: 112, height: 32) }

        override func drawFocusRingMask() {
            NSBezierPath(roundedRect: bounds, xRadius: 8, yRadius: 8).fill()
        }

        override func draw(_ dirtyRect: NSRect) {
            let pressed = isHighlighted
            let recording = monitor != nil
            let lit = config?.lit == true
            let edge: CGFloat = recording ? 1.5 : 1
            let inset = edge / 2
            let face = NSBezierPath(
                roundedRect: bounds.insetBy(dx: inset, dy: inset),
                xRadius: 8 - inset, yRadius: 8 - inset)
            let top =
                lit
                ? NSColor(srgbRed: 0.17, green: 0.25, blue: 0.31, alpha: 1)
                : NSColor(srgbRed: 0.21, green: 0.22, blue: 0.24, alpha: 1)
            let bottom =
                lit
                ? NSColor(srgbRed: 0.11, green: 0.18, blue: 0.24, alpha: 1)
                : NSColor(srgbRed: 0.155, green: 0.16, blue: 0.18, alpha: 1)
            NSGradient(starting: top, ending: bottom)?.draw(
                in: face, angle: pressed == isFlipped ? -90 : 90)
            let blue = NSColor(srgbRed: 0.27, green: 0.65, blue: 1, alpha: 1)
            let light = NSColor(srgbRed: 0.486, green: 0.788, blue: 1, alpha: 1)
            (recording ? blue : lit ? light : NSColor.white.withAlphaComponent(0.19)).setStroke()
            face.lineWidth = edge
            face.stroke()

            let label = title as NSString
            var style: [NSAttributedString.Key: Any] = [
                .foregroundColor: NSColor.white.withAlphaComponent(isEnabled ? 1 : 0.5)
            ]
            let width = max(1, bounds.width - 12)
            var size = NSSize.zero
            for pointSize in stride(from: recording ? 13 : 14, through: 12, by: -1) {
                style[.font] = NSFont.systemFont(ofSize: CGFloat(pointSize), weight: .medium)
                size = label.size(withAttributes: style)
                if size.width <= width { break }
            }
            NSGraphicsContext.saveGraphicsState()
            defer { NSGraphicsContext.restoreGraphicsState() }
            let transform = NSAffineTransform()
            transform.translateX(by: bounds.midX, yBy: bounds.midY + (pressed ? (isFlipped ? 1 : -1) : 0))
            transform.scaleX(by: min(1, width / max(1, size.width)), yBy: 1)
            transform.concat()
            label.draw(at: NSPoint(x: -size.width / 2, y: -size.height / 2), withAttributes: style)
        }

        func updateLabel() {
            guard let config else { return }
            let language = config.language
            if monitor != nil {
                title =
                    switch issue {
                    case .fnOnly: language.text("单独按 Fn", "Use Fn alone", ja: "Fn キーのみ")
                    case .missingModifier: language.text("请加修饰键", "Add a modifier", ja: "修飾キーを追加")
                    case .conflict: language.text("快捷键已占用", "Already in use", ja: "使用中です")
                    case .tapFnAgain: language.text("可再按一次 Fn", "Tap Fn again…", ja: "もう一度 Fn…")
                    case nil: language.text("按下快捷键…", "Press keys…", ja: "キーを入力…")
                    }
                setAccessibilityLabel(title)
                toolTip = language.text("按 Esc 取消录制", "Press Esc to cancel.", ja: "Esc でキャンセル")
            } else {
                title = config.shortcut.keycaps(in: language).joined()
                let spoken = config.shortcut.spoken(in: language)
                setAccessibilityLabel(language.text("修改快捷键，当前为\(spoken)", "Change shortcut, currently \(spoken)", ja: "ショートカットを変更（現在: \(spoken)）"))
                toolTip = language.text(
                    "点按后输入快捷键，也可单独按 Fn 等修饰键",
                    "Click to record a shortcut or a single modifier such as Fn.",
                    ja: "クリックしてショートカット、または Fn などの単独修飾キーを記録します。")
            }
            setAccessibilityHelp(toolTip)
            needsDisplay = true
        }

        @objc func toggleRecording() {
            if monitor != nil {
                stop()
                return
            }
            guard let window, window.isKeyWindow, window.makeFirstResponder(self) else { return }
            monitor = NSEvent.addLocalMonitorForEvents(
                matching: [.keyDown, .flagsChanged, .leftMouseDown, .rightMouseDown, .otherMouseDown]
            ) { [weak self] event in
                guard let self, self.monitor != nil else { return event }
                guard let window = self.window, window.isKeyWindow,
                    window.firstResponder === self, event.window === window
                else {
                    self.stop()
                    return event
                }
                if event.type == .keyDown || event.type == .flagsChanged {
                    self.record(event)
                    return nil
                }
                if event.type != .leftMouseDown
                    || !self.bounds.contains(self.convert(event.locationInWindow, from: nil))
                {
                    self.stop()
                }
                return event
            }
            guard monitor != nil else { return }
            NotificationCenter.default.addObserver(
                self, selector: #selector(windowResigned(_:)), name: NSWindow.didResignKeyNotification,
                object: window)
            updateLabel()
            config?.onRecording(true)
        }

        override func resignFirstResponder() -> Bool {
            guard super.resignFirstResponder() else { return false }
            stop(clearFocus: false)
            return true
        }

        @objc private func windowResigned(_ notification: Notification) { stop() }

        func stop(clearFocus: Bool = true) {
            guard let monitor else { return }
            NSEvent.removeMonitor(monitor)
            NotificationCenter.default.removeObserver(self, name: NSWindow.didResignKeyNotification, object: nil)
            pendingFn?.cancel()
            pendingFn = nil
            self.monitor = nil
            candidate = nil
            fnHeld = false
            issue = nil
            updateLabel()
            if clearFocus, let window, window.firstResponder === self {
                window.makeFirstResponder(nil)
            }
            config?.onRecording(false)
        }

        private func record(_ event: NSEvent) {
            let flags = CGEventFlags(rawValue: UInt64(event.modifierFlags.rawValue))
            let key = event.keyCode
            if event.type == .keyDown {
                pendingFn?.cancel()
                pendingFn = nil
                candidate = nil
                guard !event.isARepeat else { return }
                if key == 53 && flags.intersection(Shortcut.mask).isEmpty {
                    stop()
                    return
                }
                if fnHeld {
                    issue = .fnOnly
                    updateLabel()
                    return
                }
                commit(Shortcut(key, flags))
            } else if let modifier = Shortcut(key).standalone {
                let active = flags.intersection(Shortcut.mask.union(.maskSecondaryFn))
                if modifier == .maskSecondaryFn { fnHeld = active.contains(modifier) }
                if active.contains(modifier) {
                    candidate = active == modifier ? key : nil
                } else if candidate == key && active.isEmpty {
                    candidate = nil
                    if modifier == .maskSecondaryFn {
                        if let work = pendingFn {
                            work.cancel()
                            pendingFn = nil
                            commit(.fnDouble)
                        } else {
                            issue = .tapFnAgain
                            updateLabel()
                            let work = DispatchWorkItem { [weak self] in
                                guard let self, self.monitor != nil else { return }
                                self.pendingFn = nil
                                self.commit(.fnSingle)
                            }
                            pendingFn = work
                            DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(340), execute: work)
                        }
                    } else {
                        pendingFn?.cancel()
                        pendingFn = nil
                        commit(Shortcut(key))
                    }
                } else {
                    pendingFn?.cancel()
                    pendingFn = nil
                    candidate = nil
                }
            } else {
                pendingFn?.cancel()
                pendingFn = nil
                candidate = nil
            }
        }

        private func commit(_ shortcut: Shortcut) {
            if !shortcut.valid {
                issue = .missingModifier
            } else if config?.onChange(shortcut) == true {
                stop()
                return
            } else {
                issue = .conflict
            }
            updateLabel()
        }
    }
}
