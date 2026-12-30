import SwiftUI
import AppKit
import UserNotifications

/// Own the session independently of the dashboard window.
@MainActor
final class BackgroundSession: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    let lab = Lab()
    let tuning = Tuning()
    let optimizer = Optimizer()
    private var timer: Timer?
    private var exiting = false

    static func background() {
        for window in NSApp.windows where window.title == "M1 OverClocking Lab" && !(window is NSPanel) {
            window.orderOut(nil)
        }
        NSApp.setActivationPolicy(.accessory)
    }

    static func foreground() {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        for window in NSApp.windows where window.title == "M1 OverClocking Lab" && !(window is NSPanel) {
            if window.isMiniaturized { window.deminiaturize(nil) }
            window.makeKeyAndOrderFront(nil)
        }
    }

    func quitCompletely() {
        exiting = true
        NSApp.terminate(nil)
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        // Let macOS end the session for logout, restart and shutdown.
        let event = NSAppleEventManager.shared().currentAppleEvent
        if exiting || event?.paramDescriptor(forKeyword: AEKeyword(kAEQuitReason)) != nil {
            return .terminateNow
        }
        Self.background()
        return .terminateCancel
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        Self.foreground()
        return true
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: [.alert]) { _,_ in }
        tuning.notify = { title, message in
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = message
            let request = UNNotificationRequest(identifier: "power.session", content: content, trigger: nil)
            center.add(request) { error in
                if let error { NSLog("Power notification failed: %@", error.localizedDescription) }
            }
        }
        sample()
        let timer = Timer(timeInterval: 1, target: self, selector: #selector(sample),
                          userInfo: nil, repeats: true)
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list])
    }

    @objc private func sample() {
        lab.tick()
        tuning.update()
        if lab.reason != nil && tuning.busy { tuning.stop() }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationWillTerminate(_ notification: Notification) {
        timer?.invalidate()
        optimizer.cancel()
        tuning.stop()
        lab.stop("Quit")
    }
}

struct LabMenu: View {
    @Environment(\.openWindow) private var openWindow
    @ObservedObject var lab: Lab
    @ObservedObject var tuning: Tuning
    @ObservedObject var optimizer: Optimizer
    let quitCompletely: () -> Void

    private func showDashboard() {
        NSApp.keyWindow?.orderOut(nil)
        BackgroundSession.foreground()
        openWindow(id: "lab")
    }

    private func sensor(_ label: String, _ symbol: String, _ index: Int, _ limit: Double) -> some View {
        let reading = lab.v[index]
        let tint: Color = reading >= limit ? .orange : index == 4 ? .mint : .cyan
        return VStack(spacing: 7) {
            Label(label, systemImage: symbol)
                .font(.system(size: 11, weight: .semibold)).foregroundStyle(.white.opacity(0.78))
            Text(reading > 0 ? String(format: "%.1f°C", reading) : "—")
                .font(.system(size: 21, weight: .bold, design: .rounded)).monospacedDigit()
                .shadow(color: .black, radius: 2, y: 2)
            GeometryReader { bar in
                Capsule().fill(.white.opacity(0.13))
                    .overlay(alignment: .leading) {
                        Capsule().fill(LinearGradient(colors: [.white,tint,tint.opacity(0.6)], startPoint: .top, endPoint: .bottom))
                            .frame(width: bar.size.width * min(1, max(0, reading / limit)))
                            .shadow(color: tint.opacity(0.55), radius: 4)
                    }
            }.frame(height: 5)
        }.frame(maxWidth: .infinity)
    }

    private var display: some View {
        VStack(spacing: 14) {
            HStack(spacing: 19) {
                sensor("CPU","cpu",3,lab.limit)
                sensor("GPU","square.3.layers.3d",4,lab.limit)
                sensor("Battery","battery.75",5,40)
            }
            Divider().overlay(.white.opacity(0.18))
            HStack {
                Circle().fill(lab.reason == nil ? Color.mint : .orange).frame(width: 7,height: 7)
                    .shadow(color: lab.reason == nil ? .mint : .orange, radius: 4)
                Text(lab.reason ?? (tuning.busy ? tuning.note : "Monitoring"))
                    .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                if tuning.draw >= 0 {
                    Text(String(format: "GPU %.2f W", Double(tuning.draw)/1000))
                        .foregroundStyle(.cyan).fixedSize()
                }
            }.font(.system(size: 11,weight: .medium,design: .monospaced))
        }.padding(17).background(TerminalGlass())
    }

    private func preset(_ profile: PowerProfile) -> some View {
        let selected = tuning.selectedProfile == profile
        let empty = profile == .custom && tuning.custom == nil
        return Button {
            tuning.select(profile)
            tuning.showPower = UUID()
            showDashboard()
        } label: {
            VStack(spacing: 6) {
                InstrumentBadge(name: profile.rawValue + "Badge")
                Text(empty ? "Set custom" : profile.rawValue)
                    .font(.system(size: 12,weight: .semibold))
                    .foregroundStyle(selected ? .white : Color(white: 0.11))
            }
            .frame(maxWidth: .infinity).frame(height: 76)
            .background(LinearGradient(colors: selected ? [.cyan,.blue,Color(red:0,green:0.16,blue:0.5)] :
                 [.white, Color(white:0.95), Color(white:0.73)],startPoint:.top,endPoint:.bottom),
                 in: RoundedRectangle(cornerRadius:14))
            .overlay(RoundedRectangle(cornerRadius:14).strokeBorder(.white.opacity(0.63),lineWidth:1))
            .compositingGroup()
            .shadow(color:.black.opacity(0.85),radius:1,y:3)
            .padding(2).background(.black,in:RoundedRectangle(cornerRadius:16))
        }.buttonStyle(.plain).disabled(tuning.busy)
            .accessibilityAddTraits(selected ? .isSelected : [])
            .help(empty ? "Open the dashboard to save a profile" : "Review in Power controls")
    }

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 9) {
                InstrumentBadge(name: "Icon")
                Text("M1 OverClocking Lab").font(.system(size:17,weight:.bold))
                    .tracking(-0.55).shadow(color:.black,radius:1,y:2)
                Spacer()
                InstrumentVent()
            }
            display
            HStack {
                Text("POWER PROFILES").tracking(1.2)
                Spacer()
                if let selected = tuning.selectedProfile {
                    Text(selected.rawValue).foregroundStyle(.cyan)
                }
            }.font(.system(size:11,weight:.semibold,design:.monospaced))
            HStack(spacing:9) {
                ForEach(PowerProfile.allCases,id: \.self) { profile in preset(profile) }
            }
            if tuning.busy {
                Button("Restore Power Settings") { tuning.stop() }
                    .buttonStyle(ConsoleKey()).disabled(tuning.cancelling)
            }
            if lab.running {
                Button("Stop Stress Test (\(lab.remaining)s)") { lab.stop("Trial stopped") }
                    .buttonStyle(ConsoleKey())
            }
            if optimizer.running {
                Button("Stop Optimize") { optimizer.cancel() }.disabled(optimizer.stopping)
                    .buttonStyle(ConsoleKey())
            }
            HStack {
                Button(action: showDashboard) { Label("Open App",systemImage:"macwindow") }
                    .buttonStyle(ConsoleKey(primary:true))
                Spacer()
                Button {
                    NSApp.keyWindow?.orderOut(nil)
                    BackgroundSession.background()
                } label: { Label("Quit to Menu Bar",systemImage:"menubar.rectangle") }
                    .buttonStyle(ConsoleKey()).keyboardShortcut("q")
            }
            Button(action: quitCompletely) {
                Label("Quit Completely", systemImage:"power")
                    .font(.system(size:12, weight:.medium))
                    .foregroundStyle(.white.opacity(0.8))
            }.buttonStyle(.plain).help("Stop monitoring and request restoration of power settings")
            .keyboardShortcut("q",modifiers:[.command,.option])
        }.foregroundStyle(.white).padding(16).frame(width:354)
            .background(ConsoleShell()).padding(5).preferredColorScheme(.dark)
    }
}
