import SwiftUI
import AppKit

private let ice=Color(red:0.46,green:0.84,blue:1)
private let cobalt=Color(red:0,green:0.40,blue:0.97)
private let steel=Color(red:0.32,green:0.37,blue:0.45)
private let slate=Color(red:0.105,green:0.122,blue:0.15)
private let frost=Color(red:0.79,green:0.83,blue:0.89)
private func polish(_ colors:[Color])->LinearGradient {
    LinearGradient(colors:colors,startPoint:.top,endPoint:.bottom)
}

struct ConsoleKey:ButtonStyle {
    var primary=false
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration c:Configuration)->some View {
        let down=c.isPressed
        return c.label.font(.system(size:12,weight:.semibold))
            .foregroundStyle(primary ? Color.white : Color(white:0.09))
            .padding(.horizontal,13).frame(height:26)
            .background(polish(primary ? [ice,cobalt,cobalt,Color(red:0,green:0.2,blue:0.65)] :
                                    [.white,Color(white:0.97),frost]),in:Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(0.5),lineWidth:0.9))
            .shadow(color:.black.opacity(0.45),radius:1,y:down ? 0:2)
            .offset(y:down ? 1:0)
            .padding(2).background(Color.black.opacity(0.84),in:Capsule())
            .shadow(color:.white.opacity(0.25),radius:0.5,y:1)
            .opacity(enabled ? 1:0.6)
    }
}

struct ConsoleShell:View {
    var body:some View{
        let shell=RoundedRectangle(cornerRadius:23,style:.continuous)
        shell.fill(polish([steel,slate,.black]))
            .offset(y:3)
            .shadow(color:.black.opacity(0.34),radius:7,y:6)
            .overlay(shell.fill(polish([Color(red:0.255,green:0.28,blue:0.32),slate,Color(white:0.052)])))
            .overlay(shell.inset(by:1.6).stroke(polish([.white.opacity(0.44),.white.opacity(0.04),.white.opacity(0.2)]),lineWidth:1))
            .overlay(shell.inset(by:3).stroke(polish([.white.opacity(0.24),.clear,.clear,.black.opacity(0.74)]),lineWidth:1.4))
            .overlay(shell.strokeBorder(.black.opacity(0.88),lineWidth:1.1))
    }
}

struct TerminalGlass:View {
    var body:some View{
        let shape=RoundedRectangle(cornerRadius:13,style:.continuous)
        shape.fill(polish([.black,Color(red:0.039,green:0.068,blue:0.106),Color(red:0.02,green:0.033,blue:0.054)]))
            .overlay(shape.fill(RadialGradient(colors:[cobalt.opacity(0.15),.clear],center:.topLeading,startRadius:0,endRadius:440)))
            .overlay(shape.strokeBorder(polish([.black.opacity(0.9),.clear,.black.opacity(0.38)]),lineWidth:6).blur(radius:3).clipShape(shape))
            .overlay(shape.fill(LinearGradient(colors:[.white.opacity(0.05),.clear,.clear],startPoint:.topLeading,endPoint:.bottomTrailing)))
            .overlay(shape.strokeBorder(.black,lineWidth:2))
            .padding(2)
            .background(polish([.black,steel.opacity(0.5),frost.opacity(0.45)]),in:RoundedRectangle(cornerRadius:15,style:.continuous))
    }
}

struct InstrumentBadge:View {
    let name:String
    var body:some View {
        Image(nsImage:Bundle.main.url(forResource:name,withExtension:"png").flatMap{ NSImage(contentsOf:$0) } ?? NSImage())
            .resizable().scaledToFit().frame(width:37,height:36)
            .shadow(color:.black.opacity(0.7),radius:2,y:2)
            .accessibilityHidden(true)
    }
}
struct InstrumentVent:View {
    var body:some View {
        HStack(spacing:4){
            ForEach(0..<9,id:\.self){_ in
                Capsule().fill(Color.black).frame(width:4,height:10).shadow(color:.white.opacity(0.34),radius:0.5,y:1)
            }
        }.accessibilityHidden(true)
    }
}
struct SizeKey:View {
    @Binding var expanded:Bool
    let panel:String
    var body:some View {
        Button{expanded.toggle()}label:{
            Image(systemName:expanded ? "arrow.down.right.and.arrow.up.left":"arrow.up.left.and.arrow.down.right")
        }.buttonStyle(ConsoleKey()).help(expanded ? "Restore dashboard":"Expand "+panel)
          .accessibilityLabel(expanded ? "Restore dashboard":"Expand "+panel)
    }
}

struct OptimizerConsole:View {
    @ObservedObject var runner:Optimizer
    @Binding var expanded:Bool
    @State private var copied=false
    private var light:Color {
        if runner.stopping || runner.status.hasPrefix("Stopped"){return .orange}
        if runner.running {return cobalt}
        if runner.status=="Finished" {return .green}
        return runner.status=="Ready" ? .gray:.red
    }
    private var header:some View {
        HStack(spacing:11){
            InstrumentBadge(name:"ConsoleBadge")
            Text("M1 Air Terminal").font(.system(size:17,weight:.bold)).tracking(-0.45)
                .shadow(color:.black,radius:1,y:1)
            HStack(spacing:7){
                Circle().fill(RadialGradient(colors:[.white,light,.black],center:UnitPoint(x:0.34,y:0.29),startRadius:0.2,endRadius:8))
                    .frame(width:9,height:9).shadow(color:light,radius:4)
                Text(runner.status).font(.system(size:11,weight:.semibold,design:.monospaced)).lineLimit(1)
            }.padding(.horizontal,11).frame(height:23)
                .background(polish([.black,slate]),in:Capsule())
                .overlay(Capsule().strokeBorder(polish([.black,.white.opacity(0.28)]),lineWidth:1))
            Spacer()
            if runner.running {
                Button{runner.cancel()}label:{Label("Stop",systemImage:"stop.fill")}
                    .buttonStyle(ConsoleKey(primary:true)).disabled(runner.stopping)
            }
            Button{
                NSPasteboard.general.clearContents()
                copied=NSPasteboard.general.setString(runner.output,forType:.string)
                DispatchQueue.main.asyncAfter(deadline:.now()+1.4){copied=false}
            }label:{Label(copied ? "Copied":"Copy log",systemImage:copied ? "checkmark":"doc.on.doc")}
                .buttonStyle(ConsoleKey()).disabled(runner.output.isEmpty)
            SizeKey(expanded:$expanded,panel:"terminal")
        }.foregroundStyle(.white)
    }
    private var glass:some View {
        ScrollViewReader{ proxy in
            ScrollView {
                HStack(alignment:.top,spacing:11){
                    Text("❯").foregroundStyle(ice).shadow(color:cobalt,radius:3)
                    VStack(alignment:.leading,spacing:5){
                        Text(verbatim:runner.output.isEmpty ? (runner.running ? "Starting the pinned installer…":"Waiting for output…") : runner.output)
                            .foregroundStyle(Color(red:0.86,green:0.93,blue:1))
                            .lineSpacing(3).textSelection(.enabled).fixedSize(horizontal:false,vertical:true)
                            .frame(maxWidth:.infinity,alignment:.leading)
                        if runner.running {
                            Rectangle().fill(ice).frame(width:8,height:13).shadow(color:cobalt,radius:4)
                        }
                        Color.clear.frame(height:1).id("tail")
                    }
                }.font(.system(size:12.5,weight:.medium,design:.monospaced))
            }.onChange(of:runner.output){_,_ in proxy.scrollTo("tail",anchor:.bottom)}
            .onAppear{proxy.scrollTo("tail",anchor:.bottom)}
            .padding(.vertical,11).padding(.horizontal,16)
            .background(TerminalGlass()).environment(\.colorScheme,.dark)
        }
    }
    var body:some View {
        VStack(spacing:7){
            header.padding(.horizontal,4)
            glass
            HStack(spacing:7){
                Image(systemName:"info.circle").foregroundStyle(ice)
                Text("The installer may change Dock animations and restart the Dock. Stopping won’t undo completed changes.")
                    .font(.system(size:11.5,weight:.medium)).foregroundStyle(frost)
                Spacer()
                InstrumentVent()
            }.padding(.horizontal,6)
        }.padding(.horizontal,14).padding(.top,11).padding(.bottom,12)
            .frame(maxWidth:.infinity).frame(height:expanded ? 550:232)
            .background(ConsoleShell())
    }
}
