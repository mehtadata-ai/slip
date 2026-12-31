import Cocoa
import QuartzCore
import CoreText

// SLIP interface foundation: colour, type, worn-paint textures and springs.
// Units are design points on a canvas scaled to the window. Origin is bottom left.

// MARK: Colour
// Borrowed from the paint codes sprayed on streets before digging. Each colour has one job.
enum Ink {
    static func hex(_ h:Int,_ a:Double=1)->CGColor {
        CGColor(srgbRed:CGFloat(h>>16&255)/255,green:CGFloat(h>>8&255)/255,blue:CGFloat(h&255)/255,alpha:CGFloat(a))
    }
    static let tar=hex(0x17181B)        // wax, asphalt, outlines
    static let chalk=hex(0xF3F2EE)      // reading text over the world
    static let concrete=hex(0xB9BCBA)   // slabs and stones
    static let orange=hex(0xFF5A1F)     // painted means selected. Also the rear finger.
    static let blue=hex(0x3F8CFF)       // the front finger, and only that
    static let yellow=hex(0xFFC61A)     // timing: act now
    static let pink=hex(0xFF5C9E)       // flow, focus and discoveries
    static func fade(_ c:CGColor,_ a:Double)->CGColor {c.copy(alpha:CGFloat(a)) ?? c}
}

// MARK: Type
enum Face {
    case loud, wide, text, digits
    private static var cache=[String:NSFont]()
    func font(_ size:Double)->NSFont {
        let id="\(self)\(size)"
        if let f=Face.cache[id] {return f}
        let s=CGFloat(size)
        let f:NSFont
        switch self {
        case .loud:f = .systemFont(ofSize:s,weight:.black,width:.compressed)
        case .wide:f = .systemFont(ofSize:s,weight:.black,width:.expanded)
        case .text:f = .systemFont(ofSize:s,weight:.semibold,width:.standard)
        case .digits:
            let base=NSFont.systemFont(ofSize:s,weight:.black,width:.compressed)
            let d=base.fontDescriptor.addingAttributes([.featureSettings:[[
                NSFontDescriptor.FeatureKey.typeIdentifier:kNumberSpacingType,
                NSFontDescriptor.FeatureKey.selectorIdentifier:kMonospacedNumbersSelector]]])
            f=NSFont(descriptor:d,size:s) ?? base
        }
        Face.cache[id]=f
        return f
    }
}

enum Glyphs {
    private static var cache=[String:(CGPath,Double)]()
    static func line(_ s:String,_ face:Face,_ size:Double,_ track:Double=0)->(path:CGPath,width:Double) {
        let id="\(face)|\(size)|\(track)|\(s)"
        if let hit=cache[id] {return hit}
        let text=NSAttributedString(string:s,attributes:[.font:face.font(size),.kern:track])
        let line=CTLineCreateWithAttributedString(text)
        let out=CGMutablePath()
        for run in CTLineGetGlyphRuns(line) as! [CTRun] {
            let attrs=CTRunGetAttributes(run) as NSDictionary
            let font=attrs[kCTFontAttributeName as String] as! CTFont
            let n=CTRunGetGlyphCount(run)
            var glyphs=[CGGlyph](repeating:0,count:n),spots=[CGPoint](repeating:.zero,count:n)
            CTRunGetGlyphs(run,CFRange(),&glyphs);CTRunGetPositions(run,CFRange(),&spots)
            for i in 0..<n {
                guard let g=CTFontCreatePathForGlyph(font,glyphs[i],nil) else {continue}
                out.addPath(g,transform:CGAffineTransform(translationX:spots[i].x,y:spots[i].y))
            }
        }
        let result:(CGPath,Double)=(out,Double(CTLineGetTypographicBounds(line,nil,nil,nil))-track)
        if cache.count>600 {cache.removeAll()}
        cache[id]=result
        return result
    }
}

enum Align {case left, centre, right}

/// Vector text on the GPU compositor. The path is rebuilt only when the string or size changes.
final class TextInk:CAShapeLayer {
    private(set) var width=0.0
    private var stamp=""
    override init(){super.init();fillColor=Ink.chalk;contentsScale=Canvas.scale}
    override init(layer:Any){super.init(layer:layer)}
    required init?(coder:NSCoder){fatalError()}
    convenience init(_ s:String,_ face:Face,_ size:Double,_ colour:CGColor=Ink.chalk,align:Align = .left,track:Double=0){
        self.init();fillColor=colour;set(s,face,size,align:align,track:track)
    }
    func set(_ s:String,_ face:Face,_ size:Double,align:Align = .left,track:Double=0,maxWidth:Double=0){
        let id="\(face)|\(size)|\(align)|\(track)|\(maxWidth)|\(s)"
        guard id != stamp else {return}
        stamp=id
        var g=Glyphs.line(s,face,size,track)
        if maxWidth>0 && g.width>maxWidth {g=Glyphs.line(s,face,(size*maxWidth/g.width*2).rounded(.down)/2,track)}
        width=g.width
        let dx = align == .left ? 0:align == .centre ? -g.width/2:-g.width
        var move=CGAffineTransform(translationX:CGFloat(dx),y:0)
        path=g.path.copy(using:&move)
    }
}

/// Die-cut text: a tar outline behind paint, like the edge of a cut sticker.
/// It stays readable over a sunset or wet concrete without a panel behind it.
final class Loud:CALayer {
    let edge=TextInk(),fill=TextInk()
    var width:Double {fill.width}
    override init(){
        super.init()
        edge.fillColor=Ink.tar;edge.strokeColor=Ink.tar;edge.lineJoin = .round
        addSublayer(edge);addSublayer(fill)
    }
    override init(layer:Any){super.init(layer:layer)}
    required init?(coder:NSCoder){fatalError()}
    convenience init(_ face:Face,_ size:Double,_ colour:CGColor=Ink.chalk,_ s:String="",align:Align = .left){
        self.init();fill.fillColor=colour;set(s,face,size,align:align)
    }
    func set(_ s:String,_ face:Face,_ size:Double,align:Align = .left,track:Double=0,maxWidth:Double=0){
        edge.lineWidth=CGFloat(max(4.5,size*0.13)*Canvas.outline)
        edge.set(s,face,size,align:align,track:track,maxWidth:maxWidth)
        fill.set(s,face,size,align:align,track:track,maxWidth:maxWidth)
    }
    var colour:CGColor? {get{fill.fillColor}set{fill.fillColor=newValue}}
}

enum Canvas {
    static var scale:CGFloat=2       // pixels per design point
    static var outline=1.0           // accessibility: thicker die-cut edge
}

// MARK: Motion
enum Motion {static var reduced=false}

struct Spring {
    var x:Double,v=0.0,target:Double
    var hz:Double,damp:Double
    init(_ x:Double=0,hz:Double=3.4,damp:Double=0.62){self.x=x;target=x;self.hz=hz;self.damp=damp}
    var settled:Bool {abs(x-target)<0.0006 && abs(v)<0.004}
    mutating func snap(_ to:Double){x=to;target=to;v=0}
    @discardableResult mutating func step(_ dt:Double)->Double {
        if settled {x=target;v=0;return x}
        let w=2*Double.pi*hz,z=Motion.reduced ? 1:damp
        let n=max(1,Int((dt*240).rounded(.up))),h=dt/Double(n)
        for _ in 0..<n {
            v+=(w*w*(target-x)-2*z*w*v)*h
            x+=v*h
        }
        return x
    }
}
func mix(_ a:Double,_ b:Double,_ t:Double)->Double {a+(b-a)*t}
func clamp(_ v:Double,_ lo:Double=0,_ hi:Double=1)->Double {min(hi,max(lo,v))}
func smooth(_ t:Double)->Double {let q=clamp(t);return q*q*(3-2*q)}

// MARK: Surfaces
/// Small procedural images, generated once at launch and shared by every screen.
enum Surface {
    private static func hash(_ x:Int,_ y:Int,_ s:Int)->Double {
        var h=UInt64(bitPattern:Int64(x &* 374761393 &+ y &* 668265263 &+ s &* 2147483647))
        h=(h^(h>>13)) &* 1274126177;h^=h>>16
        return Double(h&0xffff)/65535
    }
    private static func value(_ x:Double,_ y:Double,_ s:Int)->Double {
        let i=Int(floor(x)),j=Int(floor(y)),u=smooth(x-floor(x)),v=smooth(y-floor(y))
        return mix(mix(hash(i,j,s),hash(i+1,j,s),u),mix(hash(i,j+1,s),hash(i+1,j+1,s),u),v)
    }
    private static func image(_ w:Int,_ h:Int,_ f:(Int,Int)->(Double,Double,Double,Double))->CGImage {
        var px=[UInt8](repeating:0,count:w*h*4)
        for y in 0..<h {for x in 0..<w {
            let c=f(x,y),i=(y*w+x)*4,a=clamp(c.3)
            px[i]=UInt8(clamp(c.0)*a*255);px[i+1]=UInt8(clamp(c.1)*a*255)
            px[i+2]=UInt8(clamp(c.2)*a*255);px[i+3]=UInt8(a*255)
        }}
        let data=CGDataProvider(data:Data(px) as CFData)!
        return CGImage(width:w,height:h,bitsPerComponent:8,bitsPerPixel:32,bytesPerRow:w*4,
            space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGBitmapInfo(rawValue:CGImageAlphaInfo.premultipliedLast.rawValue),
            provider:data,decode:nil,shouldInterpolate:true,intent:.defaultIntent)!
    }
    static let size=CGSize(width:1024,height:256)
    /// Cast concrete: broad staining, fine aggregate and a few air pockets.
    static let concrete:CGImage=image(1024,256){x,y in
        let X=Double(x),Y=Double(y)
        let stain=value(X/170,Y/80,1)*0.6+value(X/46,Y/30,2)*0.4
        let grain=hash(x,y,3)
        let pit=value(X/5,Y/5,4)>0.93 ? 0.17:0.0
        let k=0.675+stain*0.12+(grain-0.5)*0.055-pit
        return (k,k*1.008,k*0.995,1)
    }
    /// Kerb paint: opaque, with chips along the top edge where boards grind through it.
    static let paint:CGImage=image(1024,256){x,y in
        let X=Double(x),Y=Double(y)
        let edge=clamp(1-Y/46)
        let wear=value(X/19,Y/8,7)*0.62+value(X/5,Y/3.4,8)*0.38
        let chip=wear<edge*0.62 ? 0.0:1.0
        let fleck=value(X/3.2,Y/3.2,9)>0.965 ? 0.25:1
        let tone=1-0.07*value(X/90,Y/12,10)
        return (tone,0.353*tone,0.122*tone,chip*fleck)
    }
    /// Black wax dragged along the grinding edge.
    static let wax:CGImage=image(1024,64){x,y in
        let X=Double(x),Y=Double(y)
        let streak=value(X/130,Y/3.0,21)*0.65+value(X/24,Y/2.1,22)*0.35
        return (0.07,0.07,0.08,clamp((streak-0.40)*3.0)*0.85)
    }
    static let asphalt:CGImage=image(1024,256){x,y in
        let g=hash(x,y,31),b=value(Double(x)/3,Double(y)/3,32)
        let k=0.085+(g-0.5)*0.045+(b>0.82 ? 0.045:0)
        return (k,k*1.02,k*1.08,1)
    }
    /// Show a texture at 1:1 so it never stretches as a stone grows.
    static func window(_ layer:CALayer,_ w:Double,_ h:Double,_ seed:Int){
        let u=Double((seed*317)%560)/1024
        layer.contentsRect=CGRect(x:u,y:0,width:min(1-u,w/1024),height:min(1,h/256))
    }
}

// MARK: Marks
enum Mark {
    /// A tapered hand-painted stroke through the points, with slight wobble.
    static func arrow(_ from:CGPoint,_ to:CGPoint,head:Double=11)->CGPath {
        let p=CGMutablePath(),a=atan2(to.y-from.y,to.x-from.x)
        p.move(to:from);p.addLine(to:to)
        for s in [-1.0,1.0] {
            p.move(to:to)
            let b=Double(a)+Double.pi-s*0.62
            p.addLine(to:CGPoint(x:to.x+cos(b)*head,y:to.y+sin(b)*head))
        }
        return p
    }
    /// A loose marker loop around a chosen word. It overshoots where the pen lifts.
    static func loop(_ r:CGRect)->CGPath {
        let p=CGMutablePath(),n=40
        for i in 0...n {
            let t=Double(i)/Double(n),a=2.5+t*(2*Double.pi+0.55)
            let k=1+0.055*sin(a*2.3)+t*0.055
            let q=CGPoint(x:r.midX+cos(a)*r.width/2*k,y:r.midY+sin(a)*r.height/2*k)
            if i==0 {p.move(to:q)} else {p.addLine(to:q)}
        }
        return p
    }
    /// Paint-roller edge: a rectangle whose right side is ragged.
    static func roller(_ w:Double,_ h:Double)->CGPath {
        let p=CGMutablePath(),n=46
        p.move(to:.zero);p.addLine(to:CGPoint(x:0,y:h))
        for i in 0...n {
            // Long dry streaks with fine bristle lines between them.
            let q=Double(i),j=11+7*sin(q*0.41+1)+6*sin(q*1.7)+(i%5==0 ? 9:0)+(i%2==0 ? 3:0)
            p.addLine(to:CGPoint(x:w-j,y:h-h*Double(i)/Double(n)))
        }
        p.closeSubpath();return p
    }
}
func shape(_ path:CGPath?=nil,fill:CGColor?=nil,stroke:CGColor?=nil,_ width:Double=0)->CAShapeLayer {
    let s=CAShapeLayer();s.path=path;s.fillColor=fill;s.strokeColor=stroke;s.lineWidth=CGFloat(width)
    s.lineCap = .round;s.lineJoin = .round;s.contentsScale=Canvas.scale
    return s
}
func block(_ colour:CGColor?=nil,_ image:CGImage?=nil)->CALayer {
    let l=CALayer();l.backgroundColor=colour;l.contents=image;l.anchorPoint = .zero;l.contentsScale=1
    return l
}
/// A skateboard seen from the side. Its wheels rest on y = 0.
final class SideBoard:CALayer {
    let body=CALayer()
    override init(){
        super.init();addSublayer(body)
        let deck=CGMutablePath()
        deck.move(to:.init(x:-62,y:31));deck.addQuadCurve(to:.init(x:-40,y:21),control:.init(x:-49,y:21))
        deck.addLine(to:.init(x:40,y:21));deck.addQuadCurve(to:.init(x:62,y:31),control:.init(x:49,y:21))
        body.addSublayer(shape(deck,stroke:Ink.tar,9))
        body.addSublayer(shape(deck,stroke:Ink.hex(0xE8C08C),3))
        for x in [-31.0,31.0] {
            let truck=CGMutablePath();truck.move(to:.init(x:x-7,y:18));truck.addLine(to:.init(x:x,y:9));truck.addLine(to:.init(x:x+7,y:18))
            body.addSublayer(shape(truck,stroke:Ink.tar,5))
            body.addSublayer(shape(CGPath(ellipseIn:.init(x:x-9,y:0,width:18,height:18),transform:nil),fill:Ink.chalk,stroke:Ink.tar,3))
            body.addSublayer(shape(CGPath(ellipseIn:.init(x:x-2.5,y:6.5,width:5,height:5),transform:nil),fill:Ink.tar))
        }
    }
    override init(layer:Any){super.init(layer:layer)}
    required init?(coder:NSCoder){fatalError()}
    /// Tilt in radians. Roll shows a kickflip from the side as a change in apparent height.
    func pose(tilt:Double,roll:Double){
        var t=CATransform3DMakeTranslation(0,16,0)
        t=CATransform3DRotate(t,tilt,0,0,1)
        t=CATransform3DScale(t,1,cos(roll),1)
        body.transform=CATransform3DTranslate(t,0,-16,0)
    }
}

// MARK: Screens
enum MenuKey {case left,right,up,down,enter,back,next,previous,save}
protocol Screen:AnyObject {
    var root:CALayer {get}
    func layout(_ s:CGSize)
    func tick(_ dt:Double)
    func key(_ k:MenuKey)
    func hover(_ p:CGPoint)
    func press(_ p:CGPoint)
    func drag(_ p:CGPoint)
    func release()
}
extension Screen {
    func hover(_ p:CGPoint){}
    func press(_ p:CGPoint){}
    func drag(_ p:CGPoint){}
    func release(){}
}
