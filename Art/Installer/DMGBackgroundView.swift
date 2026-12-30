import SwiftUI
struct DMGBackgroundView:View {
    let appName:String
    let appsIconPath:String?
    let customBackgroundURL:URL?
    private func art(_ name:String)->Image {
        let folder=URL(fileURLWithPath:#filePath).deletingLastPathComponent()
        let base = name == "Arrow" ? folder : folder.deletingLastPathComponent()
        return Image(nsImage:NSImage(contentsOf:base.appendingPathComponent(name+".png"))!).resizable()
    }
    private let graphite=Color(red:0.09,green:0.11,blue:0.15)
    private let blue=Color(red:0.01,green:0.43,blue:0.94)
    var body:some View{
        ZStack{
            Color(red:0.936,green:0.936,blue:0.931)
            Canvas { ctx,sz in
                for x in stride(from:1,through:600,by:23){
                    for y in stride(from:1,through:600,by:23){
                        ctx.fill(Path(ellipseIn:CGRect(x:Double(x),y:Double(y),width:1.45,height:1.45)),with:.color(graphite.opacity(0.135)))
                    }
                }
                for j in 0...32{
                    let phase=Double(j)/32
                    var line=Path()
                    for k in 0...150{
                        let t=Double(k)/150
                        let y=220+sin(t*11+phase*3)*40+cos(t*7-phase*2)*24+(phase-0.5)*74
                        let pt=CGPoint(x:t*600,y:y)
                        if k==0{line.move(to:pt)}else{line.addLine(to:pt)}
                        if (k*23+j*13)%149==0{
                            ctx.fill(Path(ellipseIn:CGRect(x:t*600,y:y,width:3,height:3)),with:.color(blue.opacity(0.7)))
                        }
                    }
                    ctx.stroke(line,with:.color(blue.opacity(0.39)),lineWidth:0.7)
                }
            }
            art("Title").scaledToFit().frame(width:404).shadow(color:.black.opacity(0.23),radius:1,y:2).position(x:300,y:68)
            Text("APPLE SILICON     /     BUILD 08").font(.system(size:11,weight:.semibold,design:.monospaced)).tracking(1).foregroundStyle(graphite.opacity(0.74)).position(x:300,y:111)
            RoundedRectangle(cornerRadius:36).fill(.white.opacity(0.74)).frame(width:544,height:216)
                .overlay(RoundedRectangle(cornerRadius:36).strokeBorder(.white,lineWidth:2))
                .shadow(color:.black.opacity(0.12),radius:9,y:6).position(x:300,y:255)
            art("Arrow").scaledToFit().frame(width:76).shadow(color:.black.opacity(0.22),radius:3,y:5).position(x:300,y:229)
            HStack(spacing:9){
                art("Hero").scaledToFit().frame(width:93,height:93).shadow(color:.black.opacity(0.5),radius:4,y:4)
                VStack(alignment:.leading,spacing:8){
                    HStack(spacing:8){
                        Circle().fill(RadialGradient(colors:[.white,.cyan,blue,.black],center:.topLeading,startRadius:1,endRadius:12)).frame(width:10,height:10).shadow(color:blue,radius:4)
                        Text("INSTALLATION").font(.system(size:11,weight:.semibold,design:.monospaced)).tracking(1.5).foregroundStyle(.white.opacity(0.85))
                    }
                    Text("Drag the app to Applications.").font(.system(size:20,weight:.semibold)).tracking(-0.6)
                    Text("Then eject the disk and open the app.").font(.system(size:14)).foregroundStyle(.white.opacity(0.82))
                }
                Spacer()
            }.padding(.horizontal,20).foregroundStyle(.white).frame(width:514,height:117)
              .background(LinearGradient(colors:[Color(white:0.26),graphite,.black],startPoint:.top,endPoint:.bottom),in:RoundedRectangle(cornerRadius:23))
              .overlay(RoundedRectangle(cornerRadius:23).strokeBorder(.black,lineWidth:1.5))
              .overlay(RoundedRectangle(cornerRadius:21).inset(by:2).stroke(.white.opacity(0.25)))
              .shadow(color:.black.opacity(0.65),radius:1,y:3).shadow(color:.black.opacity(0.22),radius:7,y:8).position(x:300,y:452)
        }.frame(width:600,height:600).environment(\.colorScheme,.light)
    }
}
