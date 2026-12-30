import SwiftUI
import Foundation

final class Tuning: ObservableObject {
    @Published var gpu=0
    @Published var cpu=0
    @Published var efficiency=0
    @Published var watts=0
    @Published var cap=powerRead(0)
    @Published var draw=powerRead(2)
    @Published var package=powerRead(1)
    @Published var busy=false
    @Published var cancelling=false
    @Published var note="Settings stay active in the menu bar. Restore them or quit completely to end."
    private var token=""
    private var worker:Process?
    private var previous:[Int64]=[]
    private var applied=false
    private let defaults: UserDefaults
    private static let key = "savedPowerProfile.v1"
    @Published private(set) var custom: ProfileValues?
    @Published private var preferred: PowerProfile?
    @Published var showPower = UUID()
    var notify: ((String, String) -> Void)?
    private var sessionProfile: PowerProfile?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.key),
           let values = try? JSONDecoder().decode(ProfileValues.self, from: data), values.valid {
            custom = values
        }
    }
    private var admin:Bool { cpu != 0 || efficiency != 0 || watts != 0 }
    var invalid:Bool {
        (gpu==0 && !admin) || (gpu>0 && (cap<Int64(gpu)||cap>19740)) || (admin && package != -16777216)
    }
    func update(){
        cap=powerRead(0)
        package=powerRead(1)
        draw=powerRead(2)
        if busy {
            if cancelling { cancelBudget(token); return }
            if !applied && (gpu == 0 || cap == Int64(gpu)) && (!admin || package > 0) {
                applied = true
                if let profile = sessionProfile {
                    notify?("\(profile.rawValue) active", "Power controls applied. Restore them from the menu bar.")
                }
            }
            if applied {
                note="Active · No time limit. Restore now or quit completely to end."
            }
        }
    }
    func stop(){
        guard busy else {return}
        cancelling=true
        note="Restoring settings… Cancel any pending authorization prompt."
        cancelBudget(token)
    }
    func finish(_ status:Int32){
        busy=false
        worker=nil
        update()
        let restored=(gpu==0 || cap==previous[0]) && (!admin || package==previous[1])
        if !restored { note="Settings differ from baseline. Check live values and restart your Mac if needed." }
        else if status==0 {note = !applied ? "Session ended. Baseline confirmed." : "Original settings restored."}
        else if status==5 {note="Thermal stop. Original settings confirmed."}
        else {note="Authorization cancelled or driver rejected the change (\(status)). Baseline confirmed."}
        if let profile = sessionProfile {
            let result = !restored ? "needs review" : applied ? "ended" : "not applied"
            notify?("\(profile.rawValue) \(result)", note)
        }
        sessionProfile = nil
        cancelling=false
        applied=false
    }
    func apply(_ threshold:Int){
        guard !busy else{return}
        update()
        guard !invalid else{return}
        sessionProfile = selectedProfile
        previous=[cap,package]
        let p=Process()
        let path=Bundle.main.executableURL!.deletingLastPathComponent().appendingPathComponent("Budget")
        token=UUID().uuidString
        let args=[String(gpu),String(watts),String(cpu),String(getpid()),String(threshold),token,String(efficiency)]
        if admin {
            let script="""
            on run xs
                set cmd to ""
                repeat with x in xs
                    set cmd to cmd & " " & quoted form of (contents of x)
                end repeat
                do shell script cmd with prompt "M1 OverClocking Lab requests a package power budget until you restore settings or quit completely." with administrator privileges
            end run
            """
            p.executableURL=URL(fileURLWithPath:"/usr/bin/osascript")
            p.arguments=["-e",script,path.path]+args
        } else { p.executableURL=path;p.arguments=args }
        p.terminationHandler={ [weak self] proc in
            let status=proc.terminationStatus
            DispatchQueue.main.async { self?.finish(status) }
        }
        do {
            busy=true
            note=admin ? "Waiting for macOS authorization…" : "Checking GPU cap…"
            worker=p
            try p.run()
        } catch {finish(-1)}
    }
}

struct ProfileValues: Codable, Equatable {
    let cpu, efficiency, gpu, watts: Int

    static let pCores = [0,1500,1728,1956,2184,2388,2592,2772,2988,3204]
    static let eCores = [0,600,972,1332,1704,2064]
    static let gpuLimits = [0] + (2...19).map { $0 * 1000 }
    static let budgets = [0] + Array(5...12)
    var valid: Bool {
        Self.pCores.contains(cpu) && Self.eCores.contains(efficiency) &&
        Self.gpuLimits.contains(gpu) && Self.budgets.contains(watts) &&
        [cpu, efficiency, gpu, watts].contains { $0 != 0 }
    }
}

enum PowerProfile: String, CaseIterable {
    case eco = "Eco"
    case power = "Power"
    case custom = "Custom"
}

extension Tuning {
    private var current: ProfileValues {
        ProfileValues(cpu: cpu, efficiency: efficiency, gpu: gpu, watts: watts)
    }

    func settings(for profile: PowerProfile) -> ProfileValues? {
        switch profile {
        case .eco: return ProfileValues(cpu: 1956, efficiency: 1332, gpu: 6000, watts: 6)
        case .power: return ProfileValues(cpu: 3204, efficiency: 2064, gpu: 19000, watts: 12)
        case .custom: return custom
        }
    }

    var selectedProfile: PowerProfile? {
        if let preferred, settings(for: preferred) == current { return preferred }
        return PowerProfile.allCases.first { settings(for: $0) == current }
    }

    var canSave: Bool { !busy && current.valid && current != custom }

    func saveCustom() {
        guard canSave, let data = try? JSONEncoder().encode(current) else { return }
        defaults.set(data, forKey: Self.key)
        custom = current
        preferred = .custom
    }

    func select(_ profile: PowerProfile) {
        guard !busy, let values = settings(for: profile) else { return }
        preferred = profile
        (cpu, efficiency, gpu, watts) = (values.cpu, values.efficiency, values.gpu, values.watts)
    }
}
