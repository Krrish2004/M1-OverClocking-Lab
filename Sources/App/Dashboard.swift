import SwiftUI
import Charts
import WebKit

private let ink=Color(red:0.055,green:0.068,blue:0.088)
private let signal=Color(red:0,green:0.39,blue:0.87)
private let muted=Color(red:0.31,green:0.34,blue:0.39)
private let paper=Color(red:0.935,green:0.935,blue:0.93)
private let metal=LinearGradient(colors:[Color(white:1),Color(white:0.97),Color(white:0.90)],startPoint:.top,endPoint:.bottom)
private let enamel=LinearGradient(stops:[.init(color:Color(white:0.33),location:0),.init(color:Color(red:0.19,green:0.21,blue:0.25),location:0.09),.init(color:ink,location:0.59),.init(color:Color(white:0.022),location:1)],startPoint:.top,endPoint:.bottom)
private let blue=LinearGradient(colors:[Color(red:0.19,green:0.63,blue:1),signal,Color(red:0,green:0.23,blue:0.65)],startPoint:.top,endPoint:.bottom)
private func art(_ name:String)->Image {
    Image(nsImage:Bundle.main.url(forResource:name,withExtension:"png").flatMap{NSImage(contentsOf:$0)} ?? NSImage()).resizable()
}
private struct Lens:View {
    var color:Color=signal
    var body:some View {
        Circle().fill(RadialGradient(colors:[.white,.cyan,color,.black],center:UnitPoint(x:0.38,y:0.31),startRadius:0,endRadius:9))
            .frame(width:10,height:10).overlay(Circle().stroke(.black.opacity(0.65),lineWidth:1)).shadow(color:color.opacity(0.7),radius:4)
    }
}
private struct KeyStyle:ButtonStyle {
    var accent=false
    var dark=true
    @Environment(\.isEnabled) var enabled
    func makeBody(configuration c:Configuration)->some View {
        c.label.font(.system(size:13,weight:.semibold)).padding(.horizontal,16).frame(height:34)
            .foregroundStyle(dark ? Color.white:ink)
            .background(dark ? (accent ? blue:enamel):metal,in:Capsule())
            .overlay(Capsule().strokeBorder(dark ? .black.opacity(0.38):.white,lineWidth:1))
            .shadow(color:.black.opacity(0.34),radius:0.5,y:c.isPressed ? 0:2)
            .shadow(color:.black.opacity(0.16),radius:3,y:c.isPressed ? 0:4)
            .offset(y:c.isPressed ? 2:0).opacity(enabled ? 1:0.5)
    }
}
private struct Popup:NSViewRepresentable {
    @Binding var selection:Int
    let options:[Int]
    let names:[String]
    let title:String
    @Environment(\.isEnabled) var enabled
    class Action:NSObject {
        var choose:(Int)->Void={_ in}
        @objc func selectItem(_ sender:NSPopUpButton){choose(sender.indexOfSelectedItem)}
    }
    func makeCoordinator()->Action {Action()}
    func makeNSView(context:Context)->NSPopUpButton {
        let p=NSPopUpButton(frame:.zero,pullsDown:false)
        p.isBordered=false
        p.isTransparent=true
        p.target=context.coordinator
        p.action=#selector(Action.selectItem(_:))
        p.setAccessibilityLabel(title)
        p.setContentHuggingPriority(.defaultLow,for:.horizontal)
        return p
    }
    func updateNSView(_ p:NSPopUpButton,context:Context){
        if p.itemTitles != names {p.removeAllItems();p.addItems(withTitles:names)}
        p.selectItem(at:options.firstIndex(of:selection) ?? 0)
        p.isEnabled=enabled
        context.coordinator.choose={ i in if options.indices.contains(i){selection=options[i]} }
    }
}
private struct Field:View {
    var name:String
    @Binding var value:Int
    var choices:[Int]
    var unit:String
    var zero="Automatic"
    func label(_ n:Int)->String {
        if n==0 {return zero}
        return "\(n>=1000 && unit=="W" ? n/1000:n) \(unit)"
    }
    var body: some View {
        VStack(alignment:.leading,spacing:8){
            Text(name).font(.system(size:13,weight:.semibold)).padding(.leading,3)
                HStack{
                    Text(label(value)).fontWeight(.medium).foregroundStyle(value==0 ? ink:signal)
                    Spacer()
                    Image(systemName:"chevron.up.chevron.down").font(.system(size:11,weight:.bold))
                }.padding(.horizontal,13).frame(height:38).background(metal,in:RoundedRectangle(cornerRadius:12))
                    .overlay(RoundedRectangle(cornerRadius:12).strokeBorder(.white,lineWidth:1.5))
                    .shadow(color:.black.opacity(0.21),radius:1,y:2)
                    .shadow(color:.black.opacity(0.08),radius:4,y:4)
                    .overlay(Popup(selection:$value,options:choices,names:choices.map(label),title:name))

        }.frame(maxWidth:.infinity,alignment:.leading)
    }
}
private struct Wave:View {
    var body:some View {
        Canvas { ctx,size in
            let w=size.width,h=size.height
            for i in 0...Int(w/23) { for j in 0...Int(h/23) {
                ctx.fill(Path(ellipseIn:CGRect(x:Double(i*23),y:Double(j*23),width:1.5,height:1.5)),with:.color(ink.opacity(0.135)))
            }}
            for i in 0..<26 {
                let f=Double(i)/25
                var line=Path()
                for j in 0...140 {
                    let t=Double(j)/140
                    let y=h*0.53+cos(t*9+f*2)*37+sin(t*15-f*3)*25+(f-0.5)*52
                    let pt=CGPoint(x:t*w,y:y)
                    if j==0 {line.move(to:pt)}else{line.addLine(to:pt)}
                    if (i*53+j*11)%101==0 {ctx.fill(Path(ellipseIn:CGRect(x:pt.x-1.5,y:y-1.5,width:3,height:3)),with:.color(signal.opacity(0.75)))}
                }
                ctx.stroke(line,with:.color(signal.opacity(0.33)),lineWidth:0.65)
            }
        }.mask(LinearGradient(stops:[.init(color:.clear,location:0.255),.init(color:.black,location:0.38),.init(color:.black,location:0.78),.init(color:.clear,location:1)],startPoint:.leading,endPoint:.trailing))
    }
}
private struct Chip: NSViewRepresentable {
    var speed:Double
    @Binding var ready:Bool
    class Coordinator:NSObject, WKNavigationDelegate {
        var value=0.0
        var loaded=false
        var onReady:(()->Void)?
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!){
            loaded=true
            sync(webView)
        }
        func sync(_ w: WKWebView){
            w.evaluateJavaScript("window.setSpeed?.(\(value));Boolean(window.ready)"){ ok,_ in
                if (ok as? Bool)==true {w.alphaValue=1;self.onReady?()}
            }
        }
    }
    func makeCoordinator()->Coordinator{Coordinator()}
    func makeNSView(context:Context)->WKWebView {
        let w=WKWebView()
        w.setValue(false,forKey:"drawsBackground")
        w.alphaValue=0
        w.navigationDelegate=context.coordinator
        context.coordinator.onReady={ready=true}
        if let url=Bundle.main.url(forResource:"studio",withExtension:"html"){ w.loadFileURL(url,allowingReadAccessTo:url) }
        return w
    }
    func updateNSView(_ w:WKWebView,context:Context){
        let c=context.coordinator
        if c.value != speed || w.alphaValue==0 {c.value=speed;if c.loaded {c.sync(w)}}
    }
}
struct Panel:View {
    @ObservedObject var lab: Lab
    @ObservedObject var t: Tuning
    @State private var page=0
    @State private var confirmSave = false
    @State private var ready=false
    @ObservedObject var optimizer: Optimizer
    private func optimize(){
        page=3
        if !optimizer.running { optimizer.start() }
    }
    @State private var terminalExpanded=false
    @State private var historyExpanded=false
    private let labels=["Power","Stress test","History"]
    private func power(_ n:Int64)->String {n<0 ? "—":String(format:"%.2f W",Double(n)/1000)}
    private var navigation:some View {
        HStack(spacing:12){
            art("Icon").scaledToFit().frame(width:47,height:47)
            Text("MacBook Air").font(.system(size:18,weight:.bold)).tracking(-0.9)
            Spacer()
            ForEach(0..<3,id:\.self){i in
                Button{page=i}label:{
                    HStack(spacing:7){
                        Image(systemName:["slider.horizontal.3","bolt.fill","waveform.path.ecg"][i])
                        Text(labels[i]+(i==1 && lab.running ? " · \(lab.remaining)s":""))
                    }.font(.system(size:13,weight:.semibold)).padding(.horizontal,14).frame(height:34)
                        .background{if page==i {Capsule().fill(enamel).shadow(color:.black.opacity(0.29),radius:2,y:2)}}
                        .foregroundStyle(i==page ? Color.white:ink).contentShape(Capsule())
                }.buttonStyle(.plain)
            }
            Button(action:optimize){
                HStack(spacing:6){
                    Image(systemName:optimizer.running ? "hourglass":"bolt.circle.fill")
                    Text("OPTIMIZE").tracking(0.3)
                }
            }.buttonStyle(KeyStyle(accent:true))
                .help(optimizer.running ? "Show installer progress":"Run the pinned M1 Air installer here. It may change Dock animations and restart the Dock.")
            Spacer()
            Button{NSWorkspace.shared.open(URL(string:"x-apple.systempreferences:com.apple.Battery-Settings.extension")!)}label:{
                HStack{Text("Battery");Image(systemName:"arrow.up.right")}
            }.buttonStyle(KeyStyle())
        }.padding(.horizontal,11).frame(height:56)
            .background(Color.white.opacity(0.84),in:Capsule()).overlay(Capsule().strokeBorder(.white,lineWidth:1.5))
            .shadow(color:.black.opacity(0.08),radius:8,y:5)
    }
    private func clock(_ name:String,_ idx:Int,_ maxMHz:Int,_ target:Int)->some View {
        let n=lab.v[idx]
        return VStack(spacing:6){
            HStack(alignment:.firstTextBaseline){
                Text(name).font(.system(size:14,weight:.semibold))
                Spacer()
                Text(n<0 ? "—":n==0 ? "Idle":String(format:"%.0f",n)).font(.system(size:21,weight:.bold)).monospacedDigit().tracking(-0.7)
                Text("MHz").foregroundStyle(muted).font(.system(size:11,weight:.medium))
            }
            GeometryReader{ g in
                ZStack(alignment:.leading){
                    Capsule().fill(Color.black.opacity(0.14))
                    Capsule().fill(blue).frame(width:g.size.width*max(0,min(n/Double(maxMHz),1)))
                    if target>0 {Capsule().fill(ink).frame(width:3,height:11).offset(x:(g.size.width-3)*Double(target)/Double(maxMHz))}
                }.frame(height:5)
            }.frame(height:5)
            HStack{
                Text(target>0 ? "Target  \(String(target)) MHz" : "Auto")
                Spacer()
                Text("Max  \(String(maxMHz))")
            }.font(.system(size:10,weight:.medium)).foregroundStyle(muted)
        }.frame(width:246)
    }
    private var sensors:some View {
        VStack(alignment:.leading,spacing:14){
            HStack(spacing:8){
                Lens(color:lab.pressure==0 ? signal:.orange)
                Text(["NOMINAL","FAIR","SERIOUS","CRITICAL"][min(3,lab.pressure)]+" PRESSURE").font(.system(size:11,weight:.semibold,design:.monospaced)).tracking(0.6)
            }.foregroundStyle(.white.opacity(0.89))
            ForEach(3...5,id:\.self){i in
                HStack{
                    Image(systemName:["cpu","square.stack.3d.up","battery.100"][i-3]).frame(width:19).foregroundStyle(.white.opacity(0.79))
                    Text(["CPU","GPU","Battery"][i-3]).fontWeight(.medium)
                    Spacer()
                    Text(lab.v[i]>0 ? String(format:"%.1f °C",lab.v[i]):"—").font(.system(size:18,weight:.semibold)).monospacedDigit()
                }
            }
            Rectangle().fill(.white.opacity(0.2)).frame(height:1)
            HStack{Text("GPU draw");Spacer();Text(power(t.draw)).monospacedDigit().bold()}
        }.padding(19).frame(width:211).foregroundStyle(.white)
            .background(enamel,in:RoundedRectangle(cornerRadius:21))
            .overlay(RoundedRectangle(cornerRadius:21).strokeBorder(.black,lineWidth:1.5))
            .overlay(RoundedRectangle(cornerRadius:20).inset(by:2).stroke(.white.opacity(0.14),lineWidth:1))
            .shadow(color:.black.opacity(0.7),radius:0.7,y:4).shadow(color:.black.opacity(0.26),radius:8,y:10)
    }
    private var stage:some View {
        ZStack{
            Wave().allowsHitTesting(false)
            HStack{
                VStack(alignment:.leading,spacing:12){
                    art("Title").scaledToFit().frame(width:258).shadow(color:.black.opacity(0.24),radius:1.3,y:2).accessibilityLabel("M1 OverClocking Lab")
                    clock("P-cores",0,3204,t.cpu)
                    clock("E-cores",2,2064,t.efficiency)
                    clock("GPU",1,1278,0)
                }
                Spacer()
                sensors
            }.padding(.horizontal,16)
            ZStack{
                Ellipse().fill(RadialGradient(colors:[.black.opacity(0.20),.clear],center:.center,startRadius:0,endRadius:122)).frame(width:244,height:30).blur(radius:8).offset(y:126)
                if !ready {art("Hero").scaledToFit()}
                Chip(speed:max(0,min(1,lab.v[0]/3204)),ready:$ready)
            }.frame(width:310,height:310).offset(x:14,y:-7)
        }.frame(height:310)
    }
    private var powerPage:some View {
        VStack(alignment:.leading,spacing:14){
            ZStack {
                HStack{
                    Text("Power controls").font(.system(size:23,weight:.bold)).tracking(-0.8)
                    Spacer()
                    Text("GPU cap  "+power(t.cap))
                    Divider().frame(height:15).padding(.horizontal,6)
                    Text(t.package == -16777216 ? "Package  Auto":t.package>0 ? String(format:"Package  %.1f W",Double(t.package)/16777216):"Package  —")
                }.font(.system(size:13,weight:.medium)).monospacedDigit()
                HStack(spacing: 8) {
                    ForEach(PowerProfile.allCases, id: \.self) { profile in
                        let selected = t.selectedProfile == profile
                        Button {
                            if profile == .custom && t.custom == nil {
                                confirmSave = true
                            } else { t.select(profile) }
                        } label: {
                            HStack(spacing: 6) {
                                art(profile.rawValue + "Badge").scaledToFit()
                                    .frame(width: 32, height: 32)
                                    .shadow(color: .black.opacity(0.25), radius: 1, y: 1)
                                    .accessibilityHidden(true)
                                Text(profile.rawValue).font(.system(size: 13, weight: .semibold))
                                if selected { Image(systemName: "checkmark").font(.system(size: 10, weight: .bold)) }
                            }
                            .padding(.leading, 5).padding(.trailing, 13).frame(height: 36)
                            .foregroundStyle(selected ? Color.white : ink)
                            .background(selected ? enamel : metal, in: Capsule())
                            .overlay(Capsule().strokeBorder(selected ? Color.black : .white, lineWidth: 1))
                            .shadow(color: .black.opacity(0.22), radius: 2, y: 2)
                            .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                        .help(profile == .custom && t.custom == nil ? "Save your current settings" : "Load the " + profile.rawValue + " profile. Choose Apply settings to start.")
                    }
                }.disabled(t.busy)
            }
            HStack(spacing:16){
                Field(name:"P-core target",value:$t.cpu,choices:ProfileValues.pCores,unit:"MHz")
                Field(name:"E-core target",value:$t.efficiency,choices:ProfileValues.eCores,unit:"MHz")
                Field(name:"GPU limit",value:$t.gpu,choices:ProfileValues.gpuLimits,unit:"W",zero:"Unchanged")
                Field(name:"Package budget",value:$t.watts,choices:ProfileValues.budgets,unit:"W",zero:t.cpu==0 && t.efficiency==0 ? "Unchanged":"Adaptive ≤ 12 W")
            }.disabled(t.busy)
            Text("CPU targets share a budget and can miss the selected speed. CPU and package changes require admin approval.").font(.system(size:12)).foregroundStyle(muted)
            HStack{
                Lens(color:t.busy ? signal:.gray)
                Text(lab.reason ?? t.note).font(.system(size:12,weight:.medium)).lineLimit(2)
                Spacer()
                if !t.busy {
                    Button(t.custom == nil ? "Save custom" : "Update custom") { confirmSave = true }
                        .buttonStyle(KeyStyle(dark: false)).disabled(!t.canSave)
                }
                if t.busy { Button("Restore now"){t.stop()}.buttonStyle(KeyStyle()).disabled(t.cancelling) }
                else {Button("Apply settings"){t.apply(Int(lab.limit))}.buttonStyle(KeyStyle(accent:true)).disabled(t.invalid || lab.reason != nil)}
            }
        }
    }
    private var stress:some View {
        VStack(alignment:.leading,spacing:16){
            HStack{Text("Stress test").font(.system(size:23,weight:.bold));Spacer();Text("60 seconds").foregroundStyle(muted)}
            HStack(spacing:20){
                ForEach(0...2,id:\.self){i in
                    Button(["CPU","GPU","Both"][i]){lab.mode=i}.buttonStyle(KeyStyle(accent:lab.mode==i,dark:lab.mode==i)).disabled(lab.running)
                }
                Spacer()
                Picker("Stop at",selection:$lab.limit){
                    ForEach([70.0,75,80,85,90],id:\.self){n in Text("\(Int(n)) °C").tag(n)}
                }.frame(width:164).disabled(lab.running || t.busy)
            }
            Text("The cutoff applies to power settings and tests. A trial ends after one minute. Power settings stay active until restored or stopped.").font(.system(size:12)).foregroundStyle(muted)
            ProgressView(value:lab.running ? Double(60-lab.remaining)/60:0).tint(signal)
            HStack{
                Text(lab.reason ?? lab.message);Spacer()
                if lab.peak>0 {Text(String(format:"Peak %.1f °C",lab.peak))}
                Button(lab.running ? "Stop · \(lab.remaining)s":"Run 60s trial"){
                    if lab.running {lab.stop("Trial stopped")}else{lab.start()}
                }.buttonStyle(KeyStyle(accent:!lab.running)).disabled(!lab.running && lab.reason != nil)
            }
        }
    }
    private var history:some View {
        ThermalPlot(rows:lab.history,cutoff:lab.limit,expanded:$historyExpanded)
    }
    var body:some View {
        VStack(spacing:8){
            navigation
            if !(page==3 && terminalExpanded || page==2 && historyExpanded) {stage.onDisappear{ready=false}}
            if page==3 {
                OptimizerConsole(runner:optimizer,expanded:$terminalExpanded)
            } else if page==2 {
                history
            } else {
            Group{if page==0 {powerPage} else {stress}}
                .padding(.horizontal,22).frame(maxWidth:.infinity).frame(height:232)
                .background(Color.white.opacity(0.84),in:RoundedRectangle(cornerRadius:23))
                .overlay(RoundedRectangle(cornerRadius:23).strokeBorder(.white,lineWidth:1.5))
                .shadow(color:.black.opacity(0.07),radius:9,y:5)
            }
        }.padding(.horizontal,22).padding(.bottom,22).padding(.top,14).frame(width:918)
            .foregroundStyle(ink).background(paper.ignoresSafeArea()).preferredColorScheme(.light)
            .onChange(of: t.showPower) { _,_ in page = 0 }
            .alert(t.custom == nil ? "Save custom profile?" : "Replace custom profile?", isPresented: $confirmSave) {
                if t.canSave { Button(t.custom == nil ? "Save" : "Replace") { t.saveCustom() } }
                Button(t.canSave ? "Cancel" : "OK", role: .cancel) {}
            } message: {
                Text(t.canSave ? "Save all four controls on this Mac. Choose Apply settings separately to start." : "Choose at least one target or power limit before saving.")
            }
    }
}
