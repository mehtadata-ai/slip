import Cocoa
/// Original street art. Every word, character and mark was made for SLIP.
enum Graf{
    typealias Pal=(fill:Int,fade:Int,line:Int,halo:Int,shine:Int)
    static let pals:[Pal]=[(0xff6426,0xffc04a,0x14222b,0xf3ead8,0xffffff),(0x2fbfa6,0xc8fff0,0x10262e,0xff6426,0xffffff),(0xf04f7a,0xffb7a0,0x241a33,0x62f5d0,0xffffff),(0x3b6fd1,0x9fe0ff,0x101a30,0xf3c14a,0xffffff),(0xf3c14a,0xfff2b8,0x2a1c12,0xd9402a,0xffffff),(0xe8e2d2,0xffffff,0x14191e,0x1f8a86,0xffffff),(0x7a4fc9,0xe3b6ff,0x17122b,0xffd45a,0xffffff)]
    /// Blockbuster lettering: halo, shadow, outline, fade, highlight, drips. Transparent around the letters.
    static func piece(_ t:String,_ i:Int,_ w:Int=1536,_ h:Int=512,drips:Bool=true)->NSImage{art(w,h){r in
        Marks.clear(r);let p=pals[i%pals.count];var d=Dice(t.count*31+i*17+3)
        var s=Double(h)*0.86;let fn="Futura-CondensedExtraBold"
        while t.size(withAttributes:[.font:Signs.font(fn,s)]).width*1.04>Double(w)*0.90{s-=6}
        var x=(Double(w)-t.size(withAttributes:[.font:Signs.font(fn,s)]).width*1.0)/2;var paths=[(NSBezierPath,NSAffineTransform)]()
        for ch in t{
            let c=String(ch),f=Signs.font(fn,s),adv=c.size(withAttributes:[.font:f]).width
            let q=NSBezierPath();q.move(to:.zero)
            let line=CTLineCreateWithAttributedString(NSAttributedString(string:c,attributes:[.font:f]))
            for run in CTLineGetGlyphRuns(line) as! [CTRun]{var g=[CGGlyph](repeating:0,count:CTRunGetGlyphCount(run));CTRunGetGlyphs(run,CFRange(),&g)
                for k in g{if let cg=CTFontCreatePathForGlyph(f as CTFont,k,nil){q.append(bezier(cg))}}}
            let a=NSAffineTransform();a.translateX(by:x+adv/2,yBy:Double(h)*0.5-s*0.36+Double(d.range(-0.05,0.05))*Double(h));a.rotate(byDegrees:Double(d.range(-7,7)));a.scaleX(by:1.08,yBy:Double(d.range(0.94,1.10)));a.translateX(by:-adv/2,yBy:0)
            q.transform(using:a as AffineTransform);paths.append((q,a));x+=adv}
        func stroke(_ c:Int,_ lw:Double,_ dx:Double=0,_ dy:Double=0){color(c).set();for (q,_) in paths{let z=q.copy() as! NSBezierPath;z.transform(using:AffineTransform(translationByX:dx,byY:dy));z.lineWidth=lw;z.lineJoinStyle = .round;z.stroke();z.fill()}}
        let k=Double(h)/512
        stroke(p.halo,62*k);stroke(p.line,40*k,10*k,-12*k);stroke(p.line,30*k)
        for (q,_) in paths{NSGraphicsContext.saveGraphicsState();q.addClip();NSGradient(starting:color(p.fill),ending:color(p.fade))!.draw(in:r,angle:78)
            for _ in 0..<5{color(p.fade).withAlphaComponent(0.55).setFill();let z=Double(d.range(6,26))*k;NSBezierPath(ovalIn:.init(x:q.bounds.minX+Double(d.next())*q.bounds.width,y:q.bounds.minY+Double(d.next())*q.bounds.height,width:z,height:z)).fill()}
            NSGraphicsContext.restoreGraphicsState()
            color(p.shine).withAlphaComponent(0.85).setStroke();let l=NSBezierPath(),b=q.bounds;l.lineWidth=9*k;l.lineCapStyle = .round;l.move(to:.init(x:b.minX+b.width*0.16,y:b.maxY-b.height*0.10));l.line(to:.init(x:b.minX+b.width*0.34,y:b.maxY-b.height*0.07));l.stroke()}
        if drips{for _ in 0..<9{let a=paths[Int(d.next()*Float(paths.count)*0.99)].0.bounds,x=a.minX+Double(d.next())*a.width,l=Double(d.range(20,110))*k;color(p.line).setFill();NSBezierPath(roundedRect:.init(x:x,y:a.minY-l-8*k,width:6*k,height:l+20*k),xRadius:3,yRadius:3).fill()}}
    }}
    static func bezier(_ c:CGPath)->NSBezierPath{
        let b=NSBezierPath()
        c.applyWithBlock{e in let p=e.pointee.points
            switch e.pointee.type{
            case .moveToPoint:b.move(to:p[0])
            case .addLineToPoint:b.line(to:p[0])
            case .addQuadCurveToPoint:let s=b.currentPoint;b.curve(to:p[1],controlPoint1:.init(x:s.x+2/3*(p[0].x-s.x),y:s.y+2/3*(p[0].y-s.y)),controlPoint2:.init(x:p[1].x+2/3*(p[0].x-p[1].x),y:p[1].y+2/3*(p[0].y-p[1].y)))
            case .addCurveToPoint:b.curve(to:p[2],controlPoint1:p[0],controlPoint2:p[1])
            default:b.close()}}
        return b
    }
    /// One-line marker tag.
    static func tag(_ t:String,_ c:Int,_ seed:Int)->NSImage{art(768,256){r in
        Marks.clear(r);var d=Dice(seed*7+t.count);let f=["MarkerFelt-Wide","BradleyHandITCTT-Bold","Chalkduster"][seed%3];var s=170.0
        while t.size(withAttributes:[.font:Signs.font(f,s)]).width>680{s-=6}
        let a=NSAffineTransform();a.translateX(by:384,yBy:128);a.rotate(byDegrees:Double(d.range(2,8)));a.concat();Signs.text(t,Signs.font(f,s),color(c),0,-s*0.55)
        color(c).setStroke();let l=NSBezierPath();l.lineWidth=9;l.lineCapStyle = .round;l.move(to:.init(x:-250,y:-74));l.curve(to:.init(x:270,y:-62),controlPoint1:.init(x:-90,y:-104),controlPoint2:.init(x:120,y:-40));l.stroke()
        for _ in 0..<3{let x=Double(d.range(-240,240));color(c).setFill();CGRect(x:x,y:-74-Double(d.range(10,50)),width:4,height:60).fill()}
    }}
    /// Gus, the gull. One stencil hides in every location.
    static func gull(_ c:Int,_ hat:Int)->NSImage{art(512,512){r in
        Marks.clear(r);color(c).set()
        let b=NSBezierPath();b.move(to:.init(x:96,y:250));b.curve(to:.init(x:300,y:300),controlPoint1:.init(x:150,y:170),controlPoint2:.init(x:270,y:180));b.curve(to:.init(x:330,y:400),controlPoint1:.init(x:318,y:330),controlPoint2:.init(x:310,y:370));b.curve(to:.init(x:410,y:404),controlPoint1:.init(x:346,y:436),controlPoint2:.init(x:396,y:436));b.line(to:.init(x:470,y:378));b.line(to:.init(x:412,y:370));b.curve(to:.init(x:360,y:200),controlPoint1:.init(x:420,y:300),controlPoint2:.init(x:410,y:240));b.curve(to:.init(x:96,y:250),controlPoint1:.init(x:270,y:140),controlPoint2:.init(x:170,y:190));b.close();b.fill()
        for x in [250.0,300]{CGRect(x:x,y:112,width:10,height:70).fill()}
        NSBezierPath(roundedRect:.init(x:130,y:92,width:300,height:22),xRadius:11,yRadius:11).fill();for x in [180.0,350]{NSBezierPath(ovalIn:.init(x:x,y:58,width:34,height:34)).fill()}
        NSGraphicsContext.current!.compositingOperation = .destinationOut;NSColor.black.setFill();NSBezierPath(ovalIn:.init(x:376,y:392,width:15,height:15)).fill()
        let w=NSBezierPath();w.move(to:.init(x:150,y:252));w.curve(to:.init(x:320,y:270),controlPoint1:.init(x:210,y:210),controlPoint2:.init(x:290,y:220));w.lineWidth=9;w.stroke();NSGraphicsContext.current!.compositingOperation = .sourceOver
        color(c).set()
        switch hat{
        case 0:NSBezierPath(roundedRect:.init(x:326,y:428,width:96,height:14),xRadius:4,yRadius:4).fill();NSBezierPath(roundedRect:.init(x:340,y:436,width:62,height:40),xRadius:16,yRadius:16).fill()   // hard hat
        case 1:NSBezierPath(roundedRect:.init(x:334,y:424,width:76,height:54),xRadius:26,yRadius:26).fill();NSBezierPath(ovalIn:.init(x:360,y:470,width:24,height:24)).fill()                               // bobble hat
        case 2:CGRect(x:320,y:424,width:104,height:10).fill();CGRect(x:340,y:430,width:64,height:66).fill()                                                                                                // top hat
        default:let p=NSBezierPath();p.move(to:.init(x:318,y:428));p.line(to:.init(x:426,y:428));p.line(to:.init(x:410,y:470));p.line(to:.init(x:334,y:470));p.close();p.fill();CGRect(x:400,y:424,width:44,height:9).fill() // captain
        }
    }}
    static func art2(_ id:String,_ im:@escaping()->NSImage)->String{Plaza.sign(id,im,[0,0.004,0.006])}
    static func wall(_ t:String,_ i:Int)->String{art2("gw-"+t+"\(i)"){piece(t,i)}}
    static func scrawl(_ t:String,_ c:Int,_ s:Int)->String{art2("gt-"+t+"\(c)"){tag(t,c,s)}}
    static func gus(_ c:Int,_ hat:Int)->String{art2("gus\(c)-\(hat)"){gull(c,hat)}}
    static func ramp(_ v:Venue,_ i:Int)->String{
        let w=[["PIER 9","HIGH TIDE"],["STILL HERE","MIND THE GAP","WET MIX"],["DEFROST","THAW","COLD ONE"],["NINTH","NO CARS","OFF PEAK"]][v.rawValue];return wall(w[i%w.count],i+v.rawValue)}
    static func pad(_ v:Venue,_ i:Int,_ b:Bool)->String{
        let w=[["low tide","gull was here"],["poured by hand","mind yr ankles"],["keep frozen","bay 4 crew"],["late again","no skate stops"]][v.rawValue];return scrawl(w[b ? 1:0],[0xf3ead8,0xff8a3c,0x62f5d0,0xffd45a][(i+v.rawValue)%4],i+(b ? 1:0))}
}
