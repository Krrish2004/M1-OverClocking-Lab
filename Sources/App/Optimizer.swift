import Foundation
import Combine

final class Optimizer:ObservableObject {
    @Published private(set) var running=false
    @Published private(set) var stopping=false
    @Published private(set) var status="Ready"
    @Published private(set) var output=""
    private var task:Process?
    private var input:Pipe?

    func start(script:URL?=Bundle.main.url(forResource:"Optimize",withExtension:"command")){
        guard !running else{return}
        output=""
        guard let script,FileManager.default.isExecutableFile(atPath:script.path) else {
            status="Installer missing";output="The bundled Optimize.command could not be opened.";return
        }
        // script supplies the foreground pseudo-terminal required by M1 Air.
        // Keep its input pipe open for the session. No transcript is written.
        let p=Process(), source=Pipe(), sink=Pipe()
        p.executableURL=URL(fileURLWithPath:"/usr/bin/script")
        p.arguments=["-q","/dev/null","/bin/bash",script.path]
        p.currentDirectoryURL=FileManager.default.homeDirectoryForCurrentUser
        var env=ProcessInfo.processInfo.environment
        env["PATH"]="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin:/usr/local/bin"
        env["TERM"]="dumb"
        env["NO_COLOR"]="1"
        p.environment=env
        p.standardInput=source
        p.standardOutput=sink
        p.standardError=sink
        do {try p.run()} catch {
            status="Launch failed";output=error.localizedDescription;return
        }
        task=p; input=source; running=true;stopping=false;status="Running"
        DispatchQueue.global(qos:.utility).async {
            let reader=sink.fileHandleForReading
            var buffer=Data()
            while true {
                let bytes=reader.availableData
                if bytes.isEmpty {break}
                buffer.append(bytes)
                if buffer.count>48000 {buffer=Data(buffer.suffix(40000))}
                let text=String(decoding:buffer,as:UTF8.self)
                    .replacingOccurrences(of:"\r\n",with:"\n")
                    .replacingOccurrences(of:"\r",with:"\n")
                    .replacingOccurrences(of:"\u{1b}\\[[0-9;?]*[A-Za-z]",with:"",options:.regularExpression)
                DispatchQueue.main.async {self.output=text}
            }
            p.waitUntilExit()
            let result=p.terminationStatus
            DispatchQueue.main.async {
                self.status=self.stopping ? "Stopped · Check output for changes" :
                    (result==0 ? "Finished" : "Failed · Exit \(result)")
                self.task=nil;self.input=nil;self.running=false;self.stopping=false
            }
        }
    }
    func cancel(){
        guard let p=task,running,!stopping else{return}
        stopping=true;status="Stopping…"
        try? input?.fileHandleForWriting.write(contentsOf:Data([3]))
        DispatchQueue.main.asyncAfter(deadline:.now()+3){if p.isRunning {p.terminate()}}
    }
}
