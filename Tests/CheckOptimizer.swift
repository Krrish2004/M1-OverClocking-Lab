import Foundation
@main struct Check {
 static func main() throws {
    let folder=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
    defer {try? FileManager.default.removeItem(at:folder)}
    let script=folder.appendingPathComponent("test installer.command")
    let check=try String(contentsOfFile:"tty-check.sh",encoding:.utf8).replacingOccurrences(of:"exit 13",with:"")
    let o=Optimizer()
    for test in ["exit 0","exit 13","sleep 12"] {
        try (check+test+"\n").write(to:script,atomically:true,encoding:.utf8)
        try FileManager.default.setAttributes([.posixPermissions:0o700],ofItemAtPath:script.path)
        o.start(script:script)
        let stop=Date().addingTimeInterval(6)
        while o.running && stop.timeIntervalSinceNow>0 {
            RunLoop.current.run(until:Date().addingTimeInterval(0.1))
            if test.contains("sleep") && o.output.contains("passed") {o.cancel()}
        }
        print(o.status,o.output)
        guard !o.running,o.output.contains("preflight passed"),o.status.hasPrefix(test=="exit 0" ? "Finished":test=="exit 13" ? "Failed · Exit 13":"Stopped") else {exit(1)}
    }
 }
}
