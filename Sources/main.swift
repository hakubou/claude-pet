import AppKit
import Foundation
import ImageIO

// MARK: - State model

enum PetState: String {
    case idle, thinking, working, done, waiting, sleep, error

    var displayName: String {
        switch self {
        case .idle: return "待機中"
        case .thinking: return "考え中"
        case .working: return "作業中"
        case .done: return "完了"
        case .waiting: return "入力待ち"
        case .sleep: return "おやすみ"
        case .error: return "エラー"
        }
    }
}

// MARK: - Theme (image / animated-GIF assets)
//
// A "theme" is a folder of per-state assets that replaces the built-in
// hand-drawn pet. Each state may be a static PNG or an animated GIF:
//
//   ~/.claude/pet/pets/<theme>/<state>.gif|png   (no rebuild needed)
//   <App>/Contents/Resources/pets/<theme>/<state>.gif|png
//
// The active theme name comes from $CLAUDE_PET_THEME, else ~/.claude/pet/theme,
// else "builtin" (the drawn pet). A missing asset for a given state falls back
// to the built-in drawing, so partial themes are fine.

/// One state's animation: a list of frames with per-frame delays (a single
/// PNG is just a 1-frame clip). `frame(at:)` picks the frame for a given time.
struct PetClip {
    let frames: [NSImage]
    let delays: [Double]     // seconds, one per frame
    let total: Double        // 0 for a static single frame

    var isAnimated: Bool { frames.count > 1 && total > 0 }
    var aspect: Double {
        let s = frames[0].size
        return s.height > 0 ? Double(s.width / s.height) : 1
    }

    func frame(at t: Double) -> NSImage {
        if !isAnimated { return frames[0] }
        var x = t.truncatingRemainder(dividingBy: total)
        for (i, d) in delays.enumerated() {
            if x < d { return frames[i] }
            x -= d
        }
        return frames[frames.count - 1]
    }
}

final class PetTheme {
    static let shared = PetTheme()
    private var cache: [String: (clip: PetClip, mtime: TimeInterval)] = [:]
    private let userBase = URL(fileURLWithPath:
        NSString(string: "~/.claude/pet/pets").expandingTildeInPath)
    private let nameFile = URL(fileURLWithPath:
        NSString(string: "~/.claude/pet/theme").expandingTildeInPath)

    func currentThemeName() -> String {
        if let e = ProcessInfo.processInfo.environment["CLAUDE_PET_THEME"],
           !e.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return e.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let s = try? String(contentsOf: nameFile, encoding: .utf8) {
            let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
            if !t.isEmpty { return t }
        }
        return "builtin"
    }

    /// Returns the clip for a state, or nil to use the built-in drawn pet.
    func clip(for state: PetState) -> PetClip? {
        let theme = currentThemeName()
        if theme == "builtin" { return nil }

        var candidates: [URL] = []
        for ext in ["gif", "png"] {
            candidates.append(userBase.appendingPathComponent("\(theme)/\(state.rawValue).\(ext)"))
            if let res = Bundle.main.resourceURL {
                candidates.append(res.appendingPathComponent("pets/\(theme)/\(state.rawValue).\(ext)"))
            }
        }
        for url in candidates {
            let path = url.path
            guard let attr = try? FileManager.default.attributesOfItem(atPath: path),
                  let m = (attr[.modificationDate] as? Date)?.timeIntervalSince1970 else { continue }
            if let c = cache[path], c.mtime == m { return c.clip }        // cached
            if let clip = PetTheme.load(path: path) {
                cache[path] = (clip, m)                                   // (re)load on mtime change
                return clip
            }
        }
        return nil
    }

    /// Loads a PNG (1 frame) or GIF (N frames + delays) into a PetClip.
    private static func load(path: String) -> PetClip? {
        guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil) else { return nil }
        let n = CGImageSourceGetCount(src)
        if n == 0 { return nil }
        var frames: [NSImage] = []
        var delays: [Double] = []
        for i in 0..<n {
            guard let cg = CGImageSourceCreateImageAtIndex(src, i, nil) else { continue }
            frames.append(NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height)))
            var d = 0.0
            if let props = CGImageSourceCopyPropertiesAtIndex(src, i, nil) as? [CFString: Any],
               let gif = props[kCGImagePropertyGIFDictionary] as? [CFString: Any] {
                d = (gif[kCGImagePropertyGIFUnclampedDelayTime] as? Double)
                  ?? (gif[kCGImagePropertyGIFDelayTime] as? Double) ?? 0
            }
            delays.append(d <= 0 ? 0.1 : d)
        }
        if frames.isEmpty { return nil }
        let total = frames.count == 1 ? 0 : delays.reduce(0, +)
        return PetClip(frames: frames, delays: delays, total: total)
    }
}

// MARK: - Pet view (drawn into the Dock tile)

final class PetView: NSView {
    var state: PetState = .idle
    var message: String = ""
    var t: Double = 0            // accumulated animation time (sec)
    var eyeOpen: Double = 1      // 1 = open, 0 = closed (for blinking)
    var pokeUntil: Double = 0    // happy reaction when clicked

    // palette
    private let clay     = NSColor(srgbRed: 0.85, green: 0.49, blue: 0.34, alpha: 1)
    private let clayDark = NSColor(srgbRed: 0.71, green: 0.36, blue: 0.23, alpha: 1)
    private let cream    = NSColor(srgbRed: 0.99, green: 0.96, blue: 0.91, alpha: 1)
    private let ink      = NSColor(srgbRed: 0.18, green: 0.15, blue: 0.13, alpha: 1)
    private let blush    = NSColor(srgbRed: 0.95, green: 0.60, blue: 0.50, alpha: 0.55)

    override var isFlipped: Bool { false }

    override func draw(_ dirtyRect: NSRect) {
        let ctx = NSGraphicsContext.current!.cgContext
        ctx.clear(bounds)

        // The pet is drawn in a fixed 128x128 logical space and scaled to
        // fill the view, so the same code renders both the 128px Dock tile
        // and a 1024px app icon crisply.
        let scale = Double(bounds.width) / 128.0
        ctx.scaleBy(x: CGFloat(scale), y: CGFloat(scale))

        let W = 128.0, H = 128.0
        let cx = W * 0.5

        // --- per-state motion -------------------------------------------------
        var bounce: Double = 0
        var squash: Double = 0      // >0 wider/shorter
        var tilt: Double = 0

        let poking = t < pokeUntil

        switch state {
        case .idle:
            bounce = sin(t * 1.6) * 2.0
            squash = sin(t * 1.6) * 0.03
        case .thinking:
            bounce = sin(t * 2.0) * 1.5
            tilt = sin(t * 0.8) * 0.08
        case .working:
            bounce = abs(sin(t * 6.5)) * 6.0
            squash = -abs(sin(t * 6.5)) * 0.05
        case .done:
            let j = max(0, sin(t * 5.0))
            bounce = j * 10.0
            squash = (j > 0.05 ? -0.06 : 0.06)
        case .waiting:
            tilt = sin(t * 4.0) * 0.10
            bounce = sin(t * 2.0) * 1.0
        case .sleep:
            bounce = sin(t * 0.9) * 1.2
            squash = sin(t * 0.9) * 0.04
        case .error:
            tilt = sin(t * 20) * 0.05      // shiver
        }
        if poking {
            let p = (pokeUntil - t) // seconds remaining
            bounce += abs(sin((pokeUntil - t) * 12)) * 8 * min(1, p)
        }

        let baseR: Double = 40
        let cy = H * 0.46 + bounce
        let rx = baseR * (1 + squash)
        let ry = baseR * (1 - squash)

        // --- shadow -----------------------------------------------------------
        let shScale = 1.0 - min(0.5, bounce / 40.0)
        let shW = baseR * 1.7 * shScale
        let shadow = NSBezierPath(ovalIn: NSRect(x: cx - shW/2, y: H*0.10, width: shW, height: 9))
        NSColor(white: 0, alpha: 0.16).setFill()
        shadow.fill()

        // --- themed clip (static PNG or animated GIF) overrides the drawn pet -
        if let clip = PetTheme.shared.clip(for: state) {
            let img = clip.frame(at: t)
            // fit inside a ~120 box, preserving aspect, feet near the ground line
            let box = 120.0
            var w = box, h = box / clip.aspect
            if h > box { h = box; w = box * clip.aspect }
            let x = cx - w / 2
            // animated clips carry their own motion; static frames get the gentle bob
            let y = H * 0.12 + (clip.isAnimated ? 0 : bounce)
            img.draw(in: NSRect(x: x, y: y, width: w, height: h),
                     from: .zero, operation: .sourceOver, fraction: 1.0)
            return
        }

        // apply tilt around body center
        ctx.saveGState()
        ctx.translateBy(x: cx, y: cy)
        ctx.rotate(by: CGFloat(tilt))
        ctx.translateBy(x: -cx, y: -cy)

        // --- body -------------------------------------------------------------
        let bodyRect = NSRect(x: cx - rx, y: cy - ry, width: rx*2, height: ry*2)
        let body = NSBezierPath(ovalIn: bodyRect)
        clay.setFill(); body.fill()
        // rim
        clayDark.setStroke(); body.lineWidth = 2.5; body.stroke()

        // little ears
        for sgn in [-1.0, 1.0] {
            let ear = NSBezierPath(ovalIn: NSRect(x: cx + sgn*22 - 7, y: cy + ry - 6, width: 14, height: 16))
            clay.setFill(); ear.fill(); clayDark.setStroke(); ear.lineWidth = 2; ear.stroke()
        }

        // face plate (cream)
        let faceR = rx * 0.72
        let face = NSBezierPath(ovalIn: NSRect(x: cx - faceR, y: cy - faceR*0.85, width: faceR*2, height: faceR*1.7))
        cream.setFill(); face.fill()

        // --- eyes & mouth -----------------------------------------------------
        let eyeDX = faceR * 0.42
        let eyeY = cy + faceR * 0.18
        var pupilDX = 0.0, pupilDY = 0.0

        switch state {
        case .thinking:
            pupilDY = 3; pupilDX = sin(t*0.8) * 3      // eyes wandering up
        case .waiting:
            pupilDY = 1.5
        case .working:
            pupilDY = -1
        default: break
        }

        func drawEye(_ x: Double) {
            let open = eyeOpen
            switch state {
            case .done:
                // happy closed ^ ^
                let p = NSBezierPath()
                p.move(to: NSPoint(x: x-5, y: eyeY-1))
                p.curve(to: NSPoint(x: x+5, y: eyeY-1),
                        controlPoint1: NSPoint(x: x-1, y: eyeY+5),
                        controlPoint2: NSPoint(x: x+1, y: eyeY+5))
                ink.setStroke(); p.lineWidth = 2.6; p.lineCapStyle = .round; p.stroke()
            case .sleep:
                let p = NSBezierPath()
                p.move(to: NSPoint(x: x-5, y: eyeY))
                p.curve(to: NSPoint(x: x+5, y: eyeY),
                        controlPoint1: NSPoint(x: x-1, y: eyeY-4),
                        controlPoint2: NSPoint(x: x+1, y: eyeY-4))
                ink.setStroke(); p.lineWidth = 2.4; p.lineCapStyle = .round; p.stroke()
            case .error:
                for (dx1, dy1, dx2, dy2) in [(-4.0,-4.0,4.0,4.0),(-4.0,4.0,4.0,-4.0)] {
                    let p = NSBezierPath()
                    p.move(to: NSPoint(x: x+dx1, y: eyeY+dy1))
                    p.line(to: NSPoint(x: x+dx2, y: eyeY+dy2))
                    ink.setStroke(); p.lineWidth = 2.2; p.lineCapStyle = .round; p.stroke()
                }
            default:
                let h = 9.0 * open
                let w = 8.0
                let white = NSBezierPath(ovalIn: NSRect(x: x - w/2, y: eyeY - h/2, width: w, height: max(1.2, h)))
                ink.setFill(); white.fill()
                if open > 0.4 {
                    let pu = NSBezierPath(ovalIn: NSRect(x: x - 1.6 + pupilDX, y: eyeY - 1.6 + pupilDY, width: 3.2, height: 3.2))
                    NSColor.white.setFill(); pu.fill()
                }
            }
        }
        drawEye(cx - eyeDX)
        drawEye(cx + eyeDX)

        // blush
        if state == .done || state == .idle {
            for sgn in [-1.0, 1.0] {
                let b = NSBezierPath(ovalIn: NSRect(x: cx + sgn*eyeDX*1.35 - 5, y: eyeY - 12, width: 10, height: 6))
                blush.setFill(); b.fill()
            }
        }

        // mouth
        let mouthY = cy - faceR * 0.28
        let mouth = NSBezierPath()
        ink.setStroke(); ink.setFill()
        mouth.lineWidth = 2.4; mouth.lineCapStyle = .round
        switch state {
        case .done:
            mouth.move(to: NSPoint(x: cx-7, y: mouthY+2))
            mouth.curve(to: NSPoint(x: cx+7, y: mouthY+2),
                        controlPoint1: NSPoint(x: cx-3, y: mouthY-6),
                        controlPoint2: NSPoint(x: cx+3, y: mouthY-6))
            mouth.stroke()
        case .idle:
            mouth.move(to: NSPoint(x: cx-5, y: mouthY+1))
            mouth.curve(to: NSPoint(x: cx+5, y: mouthY+1),
                        controlPoint1: NSPoint(x: cx-2, y: mouthY-3),
                        controlPoint2: NSPoint(x: cx+2, y: mouthY-3))
            mouth.stroke()
        case .working, .thinking:
            let o = NSBezierPath(ovalIn: NSRect(x: cx-3, y: mouthY-3, width: 6, height: 6))
            o.fill()
        case .waiting:
            let o = NSBezierPath(ovalIn: NSRect(x: cx-2.5, y: mouthY-2.5, width: 5, height: 5))
            o.fill()
        case .sleep:
            let o = NSBezierPath(ovalIn: NSRect(x: cx-3, y: mouthY-2, width: 6, height: 4))
            o.fill()
        case .error:
            mouth.move(to: NSPoint(x: cx-6, y: mouthY-3))
            mouth.curve(to: NSPoint(x: cx+6, y: mouthY-3),
                        controlPoint1: NSPoint(x: cx-2, y: mouthY+3),
                        controlPoint2: NSPoint(x: cx+2, y: mouthY+3))
            mouth.stroke()
        }

        ctx.restoreGState()   // end tilt

        // --- accessories (screen space) --------------------------------------
        switch state {
        case .thinking:
            // "..." rising dots
            let n = Int(t * 2.5) % 4
            for i in 0..<3 {
                let a: CGFloat = i < n ? 1 : 0.15
                let dot = NSBezierPath(ovalIn: NSRect(x: cx + 26 + Double(i)*9, y: cy + ry - 4 + Double(i)*4, width: 5, height: 5))
                clayDark.withAlphaComponent(a).setFill(); dot.fill()
            }
        case .working:
            // spinner + sweat drop
            let ang = t * 6
            let sr = 10.0
            let sx = cx + 30, sy = cy + ry + 2
            for i in 0..<8 {
                let a = ang - Double(i) * 0.5
                let alpha = CGFloat(1.0 - Double(i)/8.0)
                let px = sx + cos(a) * sr, py = sy + sin(a) * sr
                let d = NSBezierPath(ovalIn: NSRect(x: px-2, y: py-2, width: 4, height: 4))
                clayDark.withAlphaComponent(alpha).setFill(); d.fill()
            }
        case .waiting:
            // "!" speech bubble, blinking
            if Int(t * 2) % 2 == 0 {
                let bx = cx + 20, by = cy + ry + 6
                let bub = NSBezierPath(roundedRect: NSRect(x: bx, y: by, width: 22, height: 24), xRadius: 6, yRadius: 6)
                NSColor.white.setFill(); bub.fill()
                clayDark.setStroke(); bub.lineWidth = 1.5; bub.stroke()
                let bang = NSMutableParagraphStyle(); bang.alignment = .center
                let s = "!" as NSString
                s.draw(in: NSRect(x: bx, y: by-1, width: 22, height: 22),
                       withAttributes: [.font: NSFont.boldSystemFont(ofSize: 16),
                                        .foregroundColor: clayDark,
                                        .paragraphStyle: bang])
            }
        case .done:
            // sparkles
            for (i, off) in [0.0, 2.0, 4.0].enumerated() {
                let ph = (t * 3 + off).truncatingRemainder(dividingBy: 3) / 3.0
                let alpha = CGFloat(1.0 - ph)
                let rr = 3.0 + ph * 6
                let ax = cx + [-34.0, 30.0, 8.0][i]
                let ay = cy + ry - 4 + [6.0, 12.0, 24.0][i] + ph * 8
                drawSparkle(at: NSPoint(x: ax, y: ay), size: rr, color: NSColor(srgbRed: 1, green: 0.82, blue: 0.35, alpha: alpha))
            }
        case .sleep:
            // Zzz
            let letters = ["z", "z", "Z"]
            for i in 0..<3 {
                let ph = (t * 0.7 + Double(i) * 0.6).truncatingRemainder(dividingBy: 2.1) / 2.1
                let alpha = CGFloat(1.0 - ph)
                let zx = cx + 24 + Double(i) * 8 + ph * 6
                let zy = cy + ry - 2 + ph * 22
                (letters[i] as NSString).draw(
                    at: NSPoint(x: zx, y: zy),
                    withAttributes: [.font: NSFont.boldSystemFont(ofSize: 12 + CGFloat(i)*3),
                                     .foregroundColor: clayDark.withAlphaComponent(alpha)])
            }
        default: break
        }
    }

    private func drawSparkle(at p: NSPoint, size: Double, color: NSColor) {
        color.setFill()
        let path = NSBezierPath()
        let s = size, s2 = size * 0.32
        path.move(to: NSPoint(x: p.x, y: p.y + s))
        path.line(to: NSPoint(x: p.x + s2, y: p.y + s2))
        path.line(to: NSPoint(x: p.x + s, y: p.y))
        path.line(to: NSPoint(x: p.x + s2, y: p.y - s2))
        path.line(to: NSPoint(x: p.x, y: p.y - s))
        path.line(to: NSPoint(x: p.x - s2, y: p.y - s2))
        path.line(to: NSPoint(x: p.x - s, y: p.y))
        path.line(to: NSPoint(x: p.x - s2, y: p.y + s2))
        path.close()
        path.fill()
    }
}

// MARK: - App delegate

final class AppDelegate: NSObject, NSApplicationDelegate {
    let petView = PetView(frame: NSRect(x: 0, y: 0, width: 128, height: 128))
    var lastState: PetState = .idle
    var lastTS: Int = 0
    var nextBlink: Double = 2.0
    var blinkPhase: Double = -1   // -1 = not blinking
    let stateURL = URL(fileURLWithPath: NSString(string: "~/.claude/pet/state.json").expandingTildeInPath)

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.dockTile.contentView = petView
        NSApp.dockTile.display()

        // animation loop (~20 fps)
        Timer.scheduledTimer(withTimeInterval: 1.0/20.0, repeats: true) { [weak self] _ in
            self?.tick(0.05)
        }
        // state polling
        Timer.scheduledTimer(withTimeInterval: 0.35, repeats: true) { [weak self] _ in
            self?.pollState()
        }
        pollState()
    }

    func tick(_ dt: Double) {
        petView.t += dt
        // blinking
        if blinkPhase >= 0 {
            blinkPhase += dt
            let d = blinkPhase
            if d < 0.07 { petView.eyeOpen = 1 - d/0.07 }
            else if d < 0.16 { petView.eyeOpen = (d-0.07)/0.09 }
            else { petView.eyeOpen = 1; blinkPhase = -1; nextBlink = petView.t + Double.random(in: 2.5...5.5) }
        } else if petView.t >= nextBlink {
            blinkPhase = 0
        }
        NSApp.dockTile.display()
    }

    func pollState() {
        var newState: PetState = .idle
        var msg = ""
        var ts = 0
        if let data = try? Data(contentsOf: stateURL),
           let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            if let s = obj["state"] as? String, let ps = PetState(rawValue: s) { newState = ps }
            msg = (obj["message"] as? String) ?? ""
            ts = (obj["ts"] as? Int) ?? (Int((obj["ts"] as? Double) ?? 0))
        }

        // "done" decays to idle after a while
        if newState == .done {
            let age = Int(Date().timeIntervalSince1970) - ts
            if age > 6 { newState = .idle }
        }

        petView.message = msg
        if newState != lastState || ts != lastTS {
            let changed = newState != lastState
            lastState = newState
            lastTS = ts
            petView.state = newState
            if changed { onStateChanged(newState, msg) }
        }
    }

    func onStateChanged(_ s: PetState, _ msg: String) {
        switch s {
        case .waiting:
            NSApp.requestUserAttention(.criticalRequest)
            NSApp.dockTile.badgeLabel = "!"
            notify(title: "ペット: 入力待ち", body: msg.isEmpty ? "Claudeがあなたの操作を待っています" : msg)
        case .done:
            NSApp.requestUserAttention(.informationalRequest)
            NSApp.dockTile.badgeLabel = "✓"
            notify(title: "ペット: 完了", body: msg.isEmpty ? "作業が完了しました" : msg)
        case .working, .thinking:
            NSApp.dockTile.badgeLabel = nil
        case .idle, .sleep:
            NSApp.dockTile.badgeLabel = nil
        case .error:
            NSApp.dockTile.badgeLabel = "×"
            notify(title: "ペット: エラー", body: msg.isEmpty ? "問題が発生しました" : msg)
        }
        NSApp.dockTile.display()
    }

    func notify(title: String, body: String) {
        // Reliable for a locally-built unsigned app: shell out to osascript.
        let esc: (String) -> String = { $0.replacingOccurrences(of: "\"", with: "'").replacingOccurrences(of: "\\", with: "") }
        let src = "display notification \"\(esc(body))\" with title \"\(esc(title))\""
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        p.arguments = ["-e", src]
        try? p.run()
    }

    // click on dock icon -> happy reaction
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        petView.pokeUntil = petView.t + 0.6
        return true
    }

    // right-click dock menu
    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        let menu = NSMenu()
        let status = NSMenuItem(title: "状態: \(lastState.displayName)", action: nil, keyEquivalent: "")
        status.isEnabled = false
        menu.addItem(status)
        if !petView.message.isEmpty {
            let m = NSMenuItem(title: petView.message, action: nil, keyEquivalent: "")
            m.isEnabled = false
            menu.addItem(m)
        }
        return menu
    }
}

// MARK: - Offscreen icon rendering

func renderPNG(state: PetState, size: Int) -> Data? {
    let v = PetView(frame: NSRect(x: 0, y: 0, width: size, height: size))
    v.state = state
    v.t = 0.6            // a frame where the sleep "Zzz" sits nicely
    if let ts = ProcessInfo.processInfo.environment["CLAUDE_PET_T"], let tv = Double(ts) {
        v.t = tv        // override for filmstrip/animation testing
    }
    v.eyeOpen = 1
    guard let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) else { return nil }
    v.cacheDisplay(in: v.bounds, to: rep)
    return rep.representation(using: .png, properties: [:])
}

// MARK: - Frame sequence -> animated GIF (no external tools needed)

func makeGIF(out: String, fps: Double, framePaths: [String]) {
    guard !framePaths.isEmpty,
          let dest = CGImageDestinationCreateWithURL(
            URL(fileURLWithPath: out) as CFURL, "com.compuserve.gif" as CFString,
            framePaths.count, nil) else { return }
    CGImageDestinationSetProperties(dest,
        [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
    let delay = 1.0 / max(1.0, fps)
    let frameProps = [kCGImagePropertyGIFDictionary:
        [kCGImagePropertyGIFUnclampedDelayTime: delay]] as CFDictionary
    for p in framePaths {
        guard let s = CGImageSourceCreateWithURL(URL(fileURLWithPath: p) as CFURL, nil),
              let img = CGImageSourceCreateImageAtIndex(s, 0, nil) else { continue }
        CGImageDestinationAddImage(dest, img, frameProps)
    }
    CGImageDestinationFinalize(dest)
}

// MARK: - Entry point

let app = NSApplication.shared
let args = CommandLine.arguments

// Assemble a GIF:  ClaudePet --make-gif <out.gif> <fps> <frame1.png> <frame2.png> ...
if let i = args.firstIndex(of: "--make-gif"), i + 2 < args.count {
    makeGIF(out: args[i + 1], fps: Double(args[i + 2]) ?? 5, framePaths: Array(args[(i + 3)...]))
    exit(0)
}
if let i = args.firstIndex(of: "--render-icon"), i + 2 < args.count {
    let st = PetState(rawValue: args[i + 1]) ?? .sleep
    if let data = renderPNG(state: st, size: 1024) {
        try? data.write(to: URL(fileURLWithPath: args[i + 2]))
    }
    exit(0)
}

let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)   // show in Dock
app.run()
