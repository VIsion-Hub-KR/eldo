// ELDO Glow: AI가 ELDO 창을 쓰는 동안 그 창 둘레에 금빛을 은은하게 그린다. 사람에게 넘기면 파란색.
// 입력: ~/.connect-ai/browser/run.json·token(daemon 주소), /api/hud/state(작업 상태), vh-glow/<space>.json(show.mjs 패치가 쓰는 창 위치).
import AppKit
import QuartzCore

let home = FileManager.default.homeDirectoryForCurrentUser.path
let base = home + "/.connect-ai/browser"
let gold = NSColor(calibratedRed: 0.87, green: 0.68, blue: 0.30, alpha: 1)
// 브라우저 창 모서리 반경. macOS 26 ELDO 창 실측 21pt(연속 곡선). macOS 15 이하는 창 모서리가 10pt다(Mac mini 15.3). 금빛 전체를 이 모서리로 자른다(2026-12-19 사용자 요청)
let corner: CGFloat = ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 26 ? 21 : 10
let blue = NSColor(calibratedRed: 0.26, green: 0.56, blue: 1.0, alpha: 1)   // 사용자에게 넘김(Your Turn): Ego Lite처럼 파란색

struct Space { let id: Int; let tab: Int; let state: String; let updated: String; let bounds: [String: Any]? }

final class GlowView: NSView {
    let container = CALayer(); let mask = CALayer(); var color = gold
    override init(frame: NSRect) {
        super.init(frame: frame); wantsLayer = true
        layer!.cornerRadius = corner; layer!.cornerCurve = .continuous; layer!.masksToBounds = true
        layer!.addSublayer(container); container.mask = mask; mask.backgroundColor = NSColor.black.cgColor
        build()
    }
    required init?(coder: NSCoder) { fatalError() }
    func build() {
        CATransaction.begin(); CATransaction.setDisableActions(true); defer { CATransaction.commit() }   // 색 바꿀 때 기본 페이드(0.25초) 없이 즉시
        container.sublayers?.forEach { $0.removeFromSuperlayer() }
        let c = color.cgColor, clear = color.withAlphaComponent(0).cgColor
        let depth: CGFloat = 230   // 금빛이 안쪽으로 번지는 폭(2026-12-19 사용자 요청으로 46의 5배)
        for edge in 0..<4 {
            let g = CAGradientLayer(); g.colors = [color.withAlphaComponent(0.42).cgColor, color.withAlphaComponent(0.16).cgColor, color.withAlphaComponent(0.05).cgColor, clear]
            g.locations = [0, 0.25, 0.6, 1]
            switch edge {
            case 0: g.startPoint = CGPoint(x: 0.5, y: 0); g.endPoint = CGPoint(x: 0.5, y: 1); g.name = "b"
            case 1: g.startPoint = CGPoint(x: 0.5, y: 1); g.endPoint = CGPoint(x: 0.5, y: 0); g.name = "t"
            case 2: g.startPoint = CGPoint(x: 0, y: 0.5); g.endPoint = CGPoint(x: 1, y: 0.5); g.name = "l"
            default: g.startPoint = CGPoint(x: 1, y: 0.5); g.endPoint = CGPoint(x: 0, y: 0.5); g.name = "r"
            }
            g.setValue(depth, forKey: "depth"); container.addSublayer(g)
        }
        let line = CALayer(); line.name = "line"; line.borderColor = c; line.borderWidth = 2
        line.cornerRadius = corner; line.cornerCurve = .continuous
        line.shadowColor = c; line.shadowRadius = 30; line.shadowOpacity = 0.9; line.shadowOffset = .zero
        container.addSublayer(line)
        let breathe = CABasicAnimation(keyPath: "opacity"); breathe.fromValue = 0.62; breathe.toValue = 1.0
        breathe.duration = 2.6; breathe.autoreverses = true; breathe.repeatCount = .infinity
        breathe.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        container.add(breathe, forKey: "breathe")
        layout()
    }
    override func layout() {
        super.layout(); let b = bounds
        CATransaction.begin(); CATransaction.setDisableActions(true)
        container.frame = b
        for l in container.sublayers ?? [] {
            let d = (l.value(forKey: "depth") as? CGFloat) ?? 230
            switch l.name {
            case "b": l.frame = CGRect(x: 0, y: 0, width: b.width, height: d)
            case "t": l.frame = CGRect(x: 0, y: b.height - d, width: b.width, height: d)
            case "l": l.frame = CGRect(x: 0, y: 0, width: d, height: b.height)
            case "r": l.frame = CGRect(x: b.width - d, y: 0, width: d, height: b.height)
            case "line": l.frame = b
            default: break
            }
        }
        if mask.animation(forKey: "rise") == nil { mask.frame = b }
        CATransaction.commit()
    }
    func rise() {
        let b = bounds; mask.anchorPoint = CGPoint(x: 0.5, y: 0); mask.frame = b
        let a = CABasicAnimation(keyPath: "bounds.size.height"); a.fromValue = 0; a.toValue = b.height
        a.duration = 1.0; a.timingFunction = CAMediaTimingFunction(controlPoints: 0.22, 0.8, 0.24, 1)
        mask.add(a, forKey: "rise")
    }
    func setColor(_ c: NSColor) { if c != color { color = c; build() } }
}

final class Glow {
    let win: NSWindow; let view: GlowView
    init() {
        win = NSWindow(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: false)
        win.isOpaque = false; win.backgroundColor = .clear; win.hasShadow = false
        win.ignoresMouseEvents = true; win.level = .normal; win.isReleasedWhenClosed = false
        // .transient: Mission Control(Exposé)에서 숨긴다. 다른 프로그램의 창이라 브라우저 미리보기에 붙지 않고 빈 금빛 상자로 따로 보이기 때문이다(2026-12-19).
        win.collectionBehavior = [.transient, .ignoresCycle, .fullScreenAuxiliary]
        win.sharingType = .readOnly
        view = GlowView(frame: .zero); win.contentView = view
    }
}

var glows: [Int: Glow] = [:]          // CG window number -> glow
var lastStatus = "init"
var spaceWin: [Int: Int] = [:]        // space id -> CG window number

func readJSON(_ p: String) -> [String: Any]? {
    guard let d = FileManager.default.contents(atPath: p) else { return nil }
    return (try? JSONSerialization.jsonObject(with: d)) as? [String: Any]
}

struct Hint { let space: Int; let tab: Int; let state: String; let ts: Double }
var hint: Hint? = nil
let isoFmt: ISO8601DateFormatter = { let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]; return f }()
func isoMs(_ s: String) -> Double { (isoFmt.date(from: s)?.timeIntervalSince1970 ?? 0) * 1000 }
var spaces: [Space] = []; var chromePid: Int = 0; var fetching = 0
// 요청을 최대 3개까지 겹쳐 보낸다. 데몬이 넘김 처리 중이면 응답 하나가 0.6초까지 늦어져, 기다리는 동안 색이 늦게 바뀌었다(2026-12-20).
// 응답은 더 나중에 보낸 요청의 것만 쓴다.
var pollSeq = 0, appliedSeq = 0
func poll() {
    if fetching >= 3 { return }   // 진행 중 요청이 많으면 이번 확인만 건너뛴다(작업 목록을 비우지 않는다)
    guard let run = readJSON(base + "/run.json"), let port = run["proxyPort"] as? Int,
          let tok = try? String(contentsOfFile: base + "/token", encoding: .utf8) else { spaces = []; return }
    chromePid = (run["chromePid"] as? Int) ?? 0
    var req = URLRequest(url: URL(string: "http://127.0.0.1:\(port)/api/hud/state?brandOnly=1")!)
    req.setValue(tok.trimmingCharacters(in: .whitespacesAndNewlines), forHTTPHeaderField: "x-cab-token"); req.timeoutInterval = 2
    fetching += 1; pollSeq += 1; let mySeq = pollSeq
    URLSession.shared.dataTask(with: req) { d, _, _ in
        var out: [Space] = []; var ok = false
        if let d, let j = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any], let ss = j["spaces"] as? [[String: Any]] {
            ok = true
            for s in ss { if let id = s["id"] as? Int { out.append(Space(id: id, tab: (s["tabId"] as? Int) ?? -1, state: (s["state"] as? String) ?? "work", updated: (s["updatedAt"] as? String) ?? "", bounds: s["tabId"] is Int ? s["vhBounds"] as? [String: Any] : nil)) } }
            if let p = j["chromePid"] as? Int, p > 0 { chromePid = p }
        }
        DispatchQueue.main.async {
            let changed = out.map { "\($0.id):\($0.state)" } != spaces.map { "\($0.id):\($0.state)" }
            fetching -= 1
            if !ok || mySeq < appliedSeq { return }   // 실패한 응답은 버린다(목록을 비우면 금빛이 깜박인다). 더 나중 요청의 응답이 이미 반영됐어도 버린다
            appliedSeq = mySeq; spaces = out
            if changed { tick() }   // 상태가 바뀌면 다음 그리기(0.1초)를 기다리지 않고 바로 그린다
        }
    }.resume()
}

func tick() {
    if spaces.isEmpty && glows.isEmpty { return }   // AI 작업이 없으면 창 목록을 읽지 않는다
    let primaryH = NSScreen.screens.first?.frame.height ?? 0
    let info = (CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]) ?? []
    var eldo: [Int: CGRect] = [:]
    for w in info where (w[kCGWindowOwnerPID as String] as? Int) == chromePid && (w[kCGWindowLayer as String] as? Int) == 0 {
        if let n = w[kCGWindowNumber as String] as? Int, let bd = w[kCGWindowBounds as String] as? NSDictionary,
           let r = CGRect(dictionaryRepresentation: bd), r.width > 200, r.height > 150 { eldo[n] = r }
    }
    var activeSpace: [Int: Int] = [:]
    var want: [Int: String] = [:]     // window -> state
    // 한 창에 작업이 여럿이면 지금 보이는 탭(최근 5초 안에 보임 기록)을, 없으면 가장 최근에 상태가 바뀐 작업을 따른다.
    // 예전에는 하나라도 넘김이면 창 전체를 파랑으로 칠해 AI Working 탭이 파랗게 보였다(2026-12-19).
    var best: [Int: (Bool, String)] = [:]
    let nowMs = Date().timeIntervalSince1970 * 1000
    for s in spaces where s.state != "done" {
        // 새 버전은 ELDO가 확인한 현재 탭을 우선한다. 구버전은 위치 파일을 유지한다.
        let position = s.bounds ?? readJSON(base + "/vh-glow/\(s.id).json")
        if let b = position, let x = b["x"] as? Double, let y = b["y"] as? Double,
           let w = b["w"] as? Double, let h = b["h"] as? Double, (b["v"] as? Bool) != false {   // AI 탭이 보이지 않으면 그리지 않는다
            let r = CGRect(x: x, y: y, width: w, height: h)
            if let m = eldo.min(by: { dist($0.value, r) < dist($1.value, r) }), dist(m.value, r) < 12 { spaceWin[s.id] = m.key }
            // 이미 연결한 창이 아직 있으면 유지한다. 낡은 위치 파일로 다른 AI 작업이 연 새 창에 옮겨 붙지 않게 한다(2026-12-19).
            else if let n = spaceWin[s.id], eldo[n] != nil {}
            else if w > 0 {
                // 보조 모니터에서는 screenX/screenY 기준이 달라 위치가 안 맞는다. 너비가 같은 ELDO 창이 하나뿐이면 그 창으로 본다.
                let claimed = Set(spaceWin.filter { $0.key != s.id }.values)
                let same = eldo.filter { !claimed.contains($0.key) && abs($0.value.width - r.width) < 3 && abs($0.value.height - r.height) < 200 }
                if same.count == 1 { spaceWin[s.id] = same.first!.key }
                // 사용자가 창을 옮기거나 크기를 바꿔 위치 파일이 낡았고 ELDO 창이 하나뿐이면 그 창이 AI 창이다.
                else if spaceWin[s.id] == nil && eldo.count == 1 { spaceWin[s.id] = eldo.first!.key }
            }
        }
        if let b = position, (b["v"] as? Bool) == false { spaceWin[s.id] = nil; continue }
        if let n = spaceWin[s.id], eldo[n] != nil {
            var human = s.state == "human" || s.state == "handoff" || s.state == "user"
            if let h = hint, nowMs - h.ts < 3000, h.space == s.id || h.tab == s.tab, h.ts > isoMs(s.updated) { human = h.state == "human" }   // 클릭 신호가 데몬 상태보다 새로우면 신호를 따른다
            var fresh = s.bounds != nil
            if let b = position, let ts = b["ts"] as? Double { fresh = nowMs - ts < 5000 && (b["v"] as? Bool) != false }
            let key = (fresh, s.updated)
            if let cur = best[n], (cur.0 && !key.0) || (cur.0 == key.0 && cur.1 >= key.1) { continue }
            activeSpace[n] = s.id; best[n] = key; want[n] = human ? "human" : "work"
        }
    }
    let live = Set(spaces.map { $0.id }); spaceWin = spaceWin.filter { live.contains($0.key) }
    for (n, g) in glows where want[n] == nil { g.win.orderOut(nil); glows[n] = nil }
    // verify.sh가 읽는 상태 파일: 지금 금빛을 그리는 ELDO 창 목록
    let status = want.keys.sorted().map { "\($0):\(activeSpace[$0]!):\(want[$0]!)" }.joined(separator: ",")
    if status != lastStatus {
        lastStatus = status
        let j: [String: Any] = ["glows": want.keys.sorted().map { ["window": $0, "space": activeSpace[$0]!, "state": want[$0]!, "frame": eldo[$0].map { [$0.minX, $0.minY, $0.width, $0.height] } ?? []] }, "ts": Int(Date().timeIntervalSince1970 * 1000)]
        if let d = try? JSONSerialization.data(withJSONObject: j) {
            try? FileManager.default.createDirectory(atPath: base + "/vh-glow", withIntermediateDirectories: true)
            try? d.write(to: URL(fileURLWithPath: base + "/vh-glow/_status.json"), options: .atomic)
        }
    }
    for (n, st) in want {
        guard let r = eldo[n] else { continue }
        let frame = NSRect(x: r.minX, y: primaryH - r.minY - r.height, width: r.width, height: r.height)
        let isNew = glows[n] == nil
        let g = glows[n] ?? Glow(); glows[n] = g
        if g.win.frame != frame { g.win.setFrame(frame, display: true) }
        g.view.setColor(st == "human" ? blue : gold)
        if isNew { g.win.order(.above, relativeTo: n) }
        keepAbove(g, n)
        if isNew { g.view.layoutSubtreeIfNeeded(); g.view.rise() }
    }
}
func dist(_ a: CGRect, _ b: CGRect) -> CGFloat { abs(a.minX - b.minX) + abs(a.minY - b.minY) + abs(a.width - b.width) + abs(a.height - b.height) }

// 창 번호 목록의 정보를 읽는다. CGWindowListCreateDescriptionFromArray는 NSNumber 배열이 아니라 CGWindowID 값 배열을 받는다(NSNumber로 넘기면 빈 결과).
func describe(_ ns: [Int]) -> [[String: Any]]? {
    let ptrs = UnsafeMutablePointer<UnsafeRawPointer?>.allocate(capacity: max(ns.count, 1)); defer { ptrs.deallocate() }
    for (i, id) in ns.enumerated() { ptrs[i] = UnsafeRawPointer(bitPattern: UInt(id)) }
    guard let arr = CFArrayCreate(nil, ptrs, ns.count, nil) else { return nil }
    return CGWindowListCreateDescriptionFromArray(arr) as? [[String: Any]]
}
// 창 이동·크기 변경을 화면 주사율로 따라간다. 금빛이 붙은 창의 위치만 읽어 가볍다(2026-12-19 사용자 요청: 하나처럼 움직이게).
func follow() {
    if glows.isEmpty { return }
    guard let info = describe(Array(glows.keys)) else { return }
    let primaryH = NSScreen.screens.first?.frame.height ?? 0
    CATransaction.begin(); CATransaction.setDisableActions(true)
    for w in info {
        guard let n = w[kCGWindowNumber as String] as? Int, let g = glows[n], let bd = w[kCGWindowBounds as String] as? NSDictionary,
              let r = CGRect(dictionaryRepresentation: bd) else { continue }
        let frame = NSRect(x: r.minX, y: primaryH - r.minY - r.height, width: r.width, height: r.height)
        if g.win.frame != frame { g.win.setFrame(frame, display: true, animate: false) }
        keepAbove(g, n, check: false)
    }
    CATransaction.commit()
}

// 클릭하면 macOS가 ELDO 창을 맨 앞으로 올려 금빛 창을 덮는다. 예전에는 0.1초마다 다시 올려 클릭마다 깜박였다(2026-12-19).
// AI 창 위에 다른 창이 없으면 금빛 창을 floating 층에 두어 ELDO 창이 덮지 못하게 한다. 다른 창이 덮고 있으면 보통 층에서 ELDO 창 바로 위에 둔다.
func eldoFront() -> Bool { chromePid > 0 && Int(NSWorkspace.shared.frontmostApplication?.processIdentifier ?? -1) == chromePid }
// floating 층은 다른 창 위에도 그려지므로, AI 창을 다른 창이 덮고 있으면(앱을 클릭으로 바꾼 경우 등) 보통 층을 쓴다.
var floatOK: [Int: Bool] = [:]
func uncovered(_ n: Int) -> Bool {
    guard let mine = describe([n]),
          let bd = mine.first?[kCGWindowBounds as String] as? NSDictionary, let r = CGRect(dictionaryRepresentation: bd),
          let above = CGWindowListCopyWindowInfo([.optionOnScreenAboveWindow, .excludeDesktopElements], CGWindowID(n)) as? [[String: Any]] else { return false }
    let me = Int(ProcessInfo.processInfo.processIdentifier)
    for w in above where (w[kCGWindowLayer as String] as? Int) == 0 && (w[kCGWindowOwnerPID as String] as? Int) != me {
        if let b = w[kCGWindowBounds as String] as? NSDictionary, let o = CGRect(dictionaryRepresentation: b), o.intersects(r) { return false }
    }
    return true
}
func keepAbove(_ g: Glow, _ n: Int, check: Bool = true) {
    // AI 창을 덮는 다른 창이 없으면 floating에 둔다. 이때는 보통 층과 보이는 모습이 같고, ELDO 창이 앞으로 올라와도 금빛을 덮지 못한다.
    if check { floatOK[n] = uncovered(n) }
    let lv: NSWindow.Level = (floatOK[n] ?? false) ? .floating : .normal
    if g.win.level != lv { g.win.level = lv; g.win.order(.above, relativeTo: lv == .normal ? n : 0); return }
    if lv == .floating || !check { return }
    // 보통 층: ELDO 창이 금빛 창보다 위에 있으면 다시 올린다
    if let above = CGWindowListCopyWindowInfo(.optionOnScreenAboveWindow, CGWindowID(g.win.windowNumber)) as? [[String: Any]], above.contains(where: { ($0[kCGWindowNumber as String] as? Int) == n }) {
        g.win.order(.above, relativeTo: n)
    }
}
func relayer() { for (n, g) in glows { keepAbove(g, n) } }

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
// AI 작업이 있으면 0.15초마다 상태를 읽어 금색↔파랑 전환을 바로 보인다(2026-12-19 사용자 요청: 1초 늦음). 작업이 없으면 0.8초.
var lastPoll = Date.distantPast
Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
    if spaces.isEmpty && Date().timeIntervalSince(lastPoll) < 0.8 { return }
    lastPoll = Date(); poll()
}
Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in tick() }
// 클릭 신호(데몬 패치 handoff-hint가 쓰는 _hint.json)를 20ms마다 확인하고 바뀌면 즉시 다시 그린다.
var hintStamp: Date? = nil
Timer.scheduledTimer(withTimeInterval: 0.02, repeats: true) { _ in
    let p = base + "/vh-glow/_hint.json"
    guard let m = (try? FileManager.default.attributesOfItem(atPath: p))?[.modificationDate] as? Date, m != hintStamp else { return }
    guard let j = readJSON(p), let st = j["state"] as? String, let ts = j["ts"] as? Double else { return }   // 쓰는 중이면 다음 확인에서 다시 읽는다
    hintStamp = m
    hint = Hint(space: (j["space"] as? Int) ?? -2, tab: (j["tab"] as? Int) ?? -2, state: st, ts: ts)
    tick(); lastPoll = .distantPast
}
// 앞 프로그램이 바뀌거나 마우스를 누르는 순간 바로 층을 맞춘다.
NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { _ in relayer() }
NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { _ in relayer() }
// 다른 창이 AI 창 위로 오거나 비키는 것을 초당 30번 확인한다(120번은 CPU 약 11%).
Timer.scheduledTimer(withTimeInterval: 1.0 / 30, repeats: true) { _ in relayer() }
let followTimer = Timer(timeInterval: 1.0 / 120, repeats: true) { _ in follow() }
RunLoop.main.add(followTimer, forMode: .common)
poll()
app.run()
