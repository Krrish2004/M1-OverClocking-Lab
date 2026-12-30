import Foundation

@main struct ProfileChecks {
    static func main() {
        let suite = UUID().uuidString
        let prefs = UserDefaults(suiteName: suite)!
        defer { prefs.removePersistentDomain(forName: suite) }
        let tuning = Tuning(defaults: prefs)
        precondition(!tuning.canSave && tuning.custom == nil)
        precondition(tuning.selectedProfile == nil)
        tuning.select(.eco)
        precondition((tuning.cpu, tuning.efficiency, tuning.gpu, tuning.watts) == (1956,1332,6000,6))
        precondition(tuning.selectedProfile == .eco && !tuning.busy)
        tuning.gpu = 5000
        precondition(tuning.selectedProfile == nil)
        tuning.saveCustom()
        let loaded = Tuning(defaults: prefs)
        loaded.select(.custom)
        precondition(loaded.gpu == 5000 && loaded.cpu == 1956 && loaded.selectedProfile == .custom)
        loaded.watts = 7
        loaded.saveCustom()
        precondition(Tuning(defaults: prefs).custom?.watts == 7)
        tuning.select(.power)
        precondition((tuning.cpu, tuning.efficiency, tuning.gpu, tuning.watts) == (3204,2064,19000,12))
        precondition(tuning.selectedProfile == .power && !tuning.busy)
        tuning.busy = true
        tuning.select(.eco)
        precondition(tuning.selectedProfile == .power)
        print("Profile checks passed")
    }
}
