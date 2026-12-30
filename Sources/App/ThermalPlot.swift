import SwiftUI

struct ThermalPlot:View {
    let rows:[Reading]
    let cutoff:Double
    @Binding var expanded:Bool
    @State private var tilt=CGSize(width:44,height:31)
    @GestureState private var shift=CGSize.zero
    private let sapphire=Color(red:0.1,green:0.59,blue:1)
    private let aqua=Color(red:0.16,green:0.88,blue:0.76)
    private func clamp(_ s:CGSize)->CGSize {
        CGSize(width:min(94,max(-80,s.width)),height:min(55,max(8,s.height)))
    }
    private func moved(_ s:CGSize)->CGSize {
        clamp(CGSize(width:tilt.width+s.width,height:tilt.height-s.height))
    }
    private func render(_ ctx:inout GraphicsContext,_ size:CGSize) {
        let d=moved(shift)
        let width=size.width-64-abs(d.width)
        let base=size.height-23
        let depth=expanded ? d.height*1.6 : min(d.height,32)
        let height=(base-depth-7)/105
        let ink=Color(red:0.76,green:0.83,blue:0.93)
        let grid=ink.opacity(0.22)
        func point(_ x:Double,_ y:Double,_ z:Double)->CGPoint {
            CGPoint(x:39+max(0,-d.width)+x*width+z*d.width,y:base-y*height-z*depth)
        }
        func path(_ pts:[CGPoint])->Path {
            var p=Path();p.addLines(pts);return p
        }
        func label(_ txt:String,_ p:CGPoint,_ anchor:UnitPoint = .center){
            ctx.draw(Text(txt).font(.system(size:10,weight:.medium)).foregroundColor(ink),at:p,anchor:anchor)
        }
        let plane=path([point(0,0,0),point(1,0,0),point(1,0,1),point(0,0,1)])
        ctx.fill(plane,with:.linearGradient(Gradient(colors:[sapphire.opacity(0.14),ink.opacity(0.05)]),startPoint:point(0,0,1),endPoint:point(0,0,0)))
        ctx.stroke(plane,with:.color(grid),lineWidth:1)
        for y in stride(from:0.0,through:100,by:25){
            ctx.stroke(path([point(0,y,0),point(0,y,1),point(1,y,1)]),with:.color(grid),lineWidth:0.8)
            label("\(Int(y))°",point(0,y,0).applying(.init(translationX:-6,y:0)),.trailing)
        }
        for i in 0...4 {
            let x=Double(i)/4
            ctx.stroke(path([point(x,0,0),point(x,0,1),point(x,100,1)]),with:.color(grid),lineWidth:0.8)
            label(i==4 ? "Now":"−\(60-i*15)s",point(x,0,0).applying(.init(translationX:0,y:13)))
        }
        let warning=Color(red:1,green:0.68,blue:0.32)
        ctx.fill(path([point(0,cutoff,0),point(1,cutoff,0),point(1,cutoff,1),point(0,cutoff,1)]),with:.color(warning.opacity(0.055)))
        for z in [0.03,0.91] {
            ctx.stroke(path([point(0,cutoff,z),point(1,cutoff,z)]),with:.color(warning.opacity(0.78)),style:StrokeStyle(lineWidth:1,dash:[4,5]))
        }
        guard let now=rows.last?.instant else{return}
        for i in [3,4] {
            let z=i==3 ? 0.91:0.03
            let hue=i==3 ? sapphire:aqua
            let shine=i==3 ? Color(red:0.62,green:0.86,blue:1):Color(red:0.68,green:1,blue:0.89)
            var last:(Double,Double,Double)?
            for row in rows {
                let x=1-(now-row.instant)/60
                let y=row.v[i]
                guard x>=0,y>0 else{last=nil;continue}
                let here=point(x,y,z)
                if let (u,v,stamp)=last,row.instant-stamp<3 {
                    let a=point(u,v,z),b=point(u,v,z+0.065),c=point(x,y,z+0.065)
                    let wall=path([a,here,point(x,0,z),point(u,0,z)])
                    ctx.fill(wall,with:.linearGradient(Gradient(colors:[hue.opacity(0.4),hue.opacity(0.025)]),startPoint:here,endPoint:point(x,0,z)))
                    let edge=path([a,here,point(x,y-3/height,z),point(u,v-3/height,z)])
                    ctx.fill(edge,with:.color(hue.opacity(0.63)))
                    ctx.fill(path([a,b,c,here]),with:.color(shine))
                    ctx.stroke(path([a,here]),with:.color(hue),style:StrokeStyle(lineWidth:2,lineCap:.round))
                    ctx.stroke(path([b,c]),with:.color(shine),lineWidth:1)
                }
                if row.id==rows.last?.id {
                    ctx.fill(Path(ellipseIn:CGRect(x:here.x-5,y:here.y-5,width:10,height:10)),with:.radialGradient(Gradient(colors:[.white,shine,hue,.black]),center:CGPoint(x:here.x-1.6,y:here.y-1.6),startRadius:0,endRadius:7))
                }
                last=(x,y,row.instant)
            }
        }
    }
    private func sensor(_ title:String,_ idx:Int,_ color:Color)->some View {
        let value=rows.last?.v[idx] ?? 0
        return HStack(spacing:7) {
            Circle().fill(RadialGradient(colors:[.white,color,.black],center:UnitPoint(x:0.32,y:0.3),startRadius:0,endRadius:8))
                .frame(width:9,height:9).shadow(color:color.opacity(0.72),radius:4)
            Text(title).foregroundStyle(color)
            Text(value>0 ? String(format:"%.1f °C",value) : "—").monospacedDigit()
        }.font(.system(size:12,weight:.semibold))
            .padding(.horizontal,11).frame(height:24)
            .background(LinearGradient(colors:[.black,Color(white:0.1)],startPoint:.top,endPoint:.bottom),in:Capsule())
            .overlay(Capsule().strokeBorder(LinearGradient(colors:[.black,.white.opacity(0.3)],startPoint:.top,endPoint:.bottom),lineWidth:1))
    }
    var body:some View {
        VStack(spacing:7){
            HStack(spacing:11){
                InstrumentBadge(name:"ThermalBadge")
                Text("Temperature history").font(.system(size:17,weight:.bold)).tracking(-0.45)
                    .shadow(color:.black,radius:1,y:1)
                Spacer()
                sensor("CPU",3,sapphire)
                sensor("GPU",4,aqua)
                Button{tilt=CGSize(width:44,height:31)}label:{Label("Reset view",systemImage:"arrow.counterclockwise")}
                    .buttonStyle(ConsoleKey())
                SizeKey(expanded:$expanded,panel:"temperature history")
            }.foregroundStyle(.white).padding(.horizontal,4)
            Canvas(renderer:render)
                .padding(.horizontal,12).padding(.vertical,9)
                .background(TerminalGlass()).contentShape(Rectangle())
                .gesture(DragGesture().updating($shift){v,s,_ in s=v.translation}.onEnded{v in tilt=moved(v.translation)})
                .accessibilityLabel("CPU and GPU temperature history over the last minute")
            HStack(spacing:8){
                Image(systemName:"move.3d").foregroundStyle(.cyan)
                Text("Drag to change the viewing angle")
                Spacer()
                Text("Last 60 seconds")
                Text("·")
                Text("Cutoff \(Int(cutoff)) °C").foregroundStyle(Color(red:1,green:0.72,blue:0.44))
                InstrumentVent().padding(.leading,10)
            }.font(.system(size:11.5,weight:.medium)).foregroundStyle(Color(white:0.84)).padding(.horizontal,6)
        }.padding(.horizontal,14).padding(.top,11).padding(.bottom,12)
            .frame(maxWidth:.infinity).frame(height:expanded ? 550:232)
            .background(ConsoleShell())
    }
}
