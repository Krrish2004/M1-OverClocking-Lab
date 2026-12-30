import SwiftUI
import Charts
import AppKit

struct Reading: Identifiable {
    let id: Int
    let instant=ProcessInfo.processInfo.systemUptime
    let v: [Double]
}
final class Lab: ObservableObject {
    @Published var v = Array(repeating: 0.0, count: 6)
    @Published var history = [Reading]()
    @Published var mode = 2
    @Published var remaining = 0
    @Published var message = "Ready for a 60-second trial"
    @Published var peak = 0.0
    @Published var limit = 85.0
    @Published var workers = [Process]()
    var end = 0.0
    var sequence = 0
    var running: Bool { !workers.isEmpty }
    var pressure: Int { ProcessInfo.processInfo.thermalState.rawValue }
    var reason: String? {
        if v[3...5].contains(where: {$0 <= 0}) { return "Waiting for temperature sensors" }
        if max(v[3],v[4]) >= limit { return "Temperature limit reached" }
        if v[5] >= 40 { return "Battery temperature limit reached" }
        if pressure >= 2 { return "Elevated thermal pressure" }
        return nil
    }
    func tick() {
        var a = [Double](repeating:0,count:6)
        readSensors(&a)
        v = a
        sequence += 1
        history.append(Reading(id:sequence,v:a))
        if history.count > 60 { history.removeFirst() }
        if running {
            peak = max(peak,a[3],a[4])
            remaining = max(0,Int(ceil(end - ProcessInfo.processInfo.systemUptime)))
            if let why = reason { stop(why) }
            else if remaining == 0 { stop("Trial finished") }
            else if workers.contains(where:{!$0.isRunning}) { stop("A worker exited early") }
        }
    }
    func start() {
        guard !running else {return}
        tick()
        if let why = reason { message = why; return }
        peak = max(v[3],v[4])
        end = ProcessInfo.processInfo.systemUptime + 60
        remaining = 60
        let names = (mode == 1 ? [] : Array(repeating:"CpuTrial",count:8)) + (mode == 0 ? [] : ["GpuTrial"])
        do {
            for name in names {
                let p = Process()
                p.executableURL = Bundle.main.executableURL!.deletingLastPathComponent().appendingPathComponent(name)
                try p.run()
                workers.append(p)
            }
            message = "Trial running"
        } catch { stop("Unable to start trial") }
    }
    func stop(_ why:String) {
        for w in workers where w.isRunning { w.terminate() }
        workers.removeAll()
        remaining = 0
        message = why
    }
}
@main struct ClockApp: App {
    init(){
        let checkDuration=CommandLine.arguments.contains("--duration-check")
        if checkDuration || CommandLine.arguments.contains("--power-check"){
            let t=Tuning()
            let original=t.cap
            guard original==19740, t.package == -16777216 else { exit(9) }
            t.gpu=checkDuration ? 19000 : 4000
            t.apply(85)
            for _ in 0..<20 {
                RunLoop.current.run(until:Date().addingTimeInterval(0.1))
                t.update()
                if t.cap==Int64(t.gpu) { break }
            }
            if checkDuration {
                for _ in 0..<65 {
                    RunLoop.current.run(until:Date().addingTimeInterval(1))
                    t.update()
                    if !t.busy || t.cap != Int64(t.gpu) {break}
                }
            }
            let applied=t.cap
            t.stop()
            for _ in 0..<40 {
                RunLoop.current.run(until:Date().addingTimeInterval(0.1))
                if !t.busy {break}
                t.update()
            }
            print("initial",original,"requested",t.gpu,"read",applied,"final",t.cap,t.note)
            guard applied==Int64(t.gpu), !t.busy, t.cap==original else {exit(10)}
            exit(0)
        }
        if CommandLine.arguments.contains("--check"){
            let lab=Lab()
            lab.tick()
            guard lab.reason == nil else {exit(2)}
            lab.start()
            guard lab.workers.count == 9 else {exit(3)}
            for _ in 0..<4 {sleep(1);lab.tick();print(lab.v)}
            let procs=lab.workers
            lab.stop("Test complete")
            for p in procs {p.waitUntilExit()}
            guard procs.count==9,lab.history.contains(where:{$0.v[0]>0 && $0.v[1]>0}) else {exit(4)}
            for m in 0...1 {
                lab.mode=m
                lab.start()
                let subset=lab.workers
                guard subset.count == (m==0 ? 8 : 1) else {exit(6)}
                lab.end = 0
                sleep(1)
                lab.tick()
                guard lab.workers.isEmpty,lab.message=="Trial finished" else {exit(7)}
                for p in subset {p.waitUntilExit()}
            }
            lab.v[3]=91
            guard lab.reason != nil else {exit(5)}
            print("PASS");exit(0)
        }
    }
    @NSApplicationDelegateAdaptor(BackgroundSession.self) private var session

    var body: some Scene {
        Window("M1 OverClocking Lab", id: "lab") {
            Panel(lab: session.lab, t: session.tuning, optimizer: session.optimizer)
                .onAppear { NSApp.setActivationPolicy(.regular) }
                .onDisappear { NSApp.setActivationPolicy(.accessory) }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .commands {
            CommandGroup(replacing: .appTermination) {
                Button("Quit to Menu Bar") { BackgroundSession.background() }
                    .keyboardShortcut("q")
                Button("Quit Completely") { session.quitCompletely() }
                    .keyboardShortcut("q", modifiers: [.command, .option])
            }
        }

        MenuBarExtra {
            LabMenu(lab: session.lab, tuning: session.tuning, optimizer: session.optimizer, quitCompletely: session.quitCompletely)
        } label: {
            Image(nsImage: Self.statusIcon).accessibilityLabel("M1 OverClocking Lab")
        }
        .menuBarExtraStyle(.window)
    }

    private static let statusIcon: NSImage = {
        let icon = Bundle.main.url(forResource:"Icon",withExtension:"png")
            .flatMap { NSImage(contentsOf:$0) } ?? NSApplication.shared.applicationIconImage!
        icon.size = NSSize(width:22,height:22)
        icon.isTemplate = false
        return icon
    }()
}
