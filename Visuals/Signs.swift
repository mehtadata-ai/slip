import Cocoa
/// Original signage and artwork. Every name, mark and mural here was drawn for SLIP.
enum Signs{
    static func font(_ n:String,_ s:Double)->NSFont{NSFont(name:n,size:s) ?? NSFont.systemFont(ofSize:s,weight:.black)}
    static func text(_ t:String,_ f:NSFont,_ c:NSColor,_ x:Double,_ y:Double,center:Bool=true,kern:Double=0){
        let a:[NSAttributedString.Key:Any]=[.font:f,.foregroundColor:c,.kern:kern]
        let s=t.size(withAttributes:a);t.draw(at:CGPoint(x:center ? x-s.width/2:x,y:y),withAttributes:a)
    }
    static func grime(_ r:CGRect,_ n:Int,_ seed:Int,_ a:Double=0.10){
        var d=Dice(seed)
        for _ in 0..<n{
            NSColor(white:Double(d.range(0,0.3)),alpha:Double(d.next())*a).setFill()
            let w=Double(d.range(1,5)),h=Double(d.range(2,40))
            CGRect(x:Double(d.next())*r.width,y:Double(d.next())*r.height,width:w,height:h).fill()
        }
    }
    static func board(_ t:String,_ sub:String,_ bg:Int,_ fg:Int,_ seed:Int)->NSImage{
        art(1024,256){r in
            color(bg).setFill();r.fill()
            color(fg).setStroke();let b=NSBezierPath(rect:r.insetBy(dx:16,dy:16));b.lineWidth=5;b.stroke()
            var size=168.0
            while t.size(withAttributes:[.font:font("DINCondensed-Bold",size),.kern:6]).width>920{size-=6}
            text(t,font("DINCondensed-Bold",size),color(fg),512,sub.isEmpty ? 40:66,kern:6)
            if !sub.isEmpty{text(sub,font("HelveticaNeue-Bold",32),color(fg),512,30,kern:9)}
            grime(r,900,seed)
        }
    }
    static func neon(_ t:String,_ c:Int,_ name:String="Futura-Bold",_ size:Double=170)->NSImage{
        art(1024,256){r in
            NSColor(white:0,alpha:0).setFill();r.fill()
            let f=font(name,size);let a:[NSAttributedString.Key:Any]=[.font:f,.foregroundColor:color(c),.strokeColor:color(c),.strokeWidth:-2,.kern:8]
            let s=t.size(withAttributes:a);t.draw(at:CGPoint(x:512-s.width/2,y:128-s.height/2),withAttributes:a)
        }
    }
    static func blade(_ t:String,_ bg:Int,_ fg:Int)->NSImage{
        art(192,768){r in
            color(bg).setFill();r.fill()
            for (i,ch) in t.enumerated(){text(String(ch),font("DINCondensed-Bold",128),color(fg),96,Double(768-130-i*Int(720/max(1,t.count)))+4)}
        }
    }
    static let mural={()->NSImage in art(2048,1024){r in
        color(0x15303a).setFill();r.fill()
        // Sun, swell and a board flying through it.
        color(0xff6a2b).setFill();NSBezierPath(ovalIn:CGRect(x:1180,y:330,width:560,height:560)).fill()
        color(0xffb36a).setFill();NSBezierPath(ovalIn:CGRect(x:1270,y:420,width:380,height:380)).fill()
        let sw=[0x0f5c66,0x1e8a86,0x59d6bc,0xf3e6cf,0x123d4b]
        for k in 0..<5{
            let p=NSBezierPath();p.move(to:CGPoint(x:0,y:0))
            for i in 0...64{
                let x=Double(i)*32,y=430-Double(k)*92+sin(x*0.0062+Double(k)*1.3)*90+sin(x*0.017+Double(k)*2)*26
                p.line(to:CGPoint(x:x,y:y))
            }
            p.line(to:CGPoint(x:2048,y:0));p.close();color(sw[k]).setFill();p.fill()
        }
        NSGraphicsContext.saveGraphicsState()
        let t=NSAffineTransform();t.translateX(by:700,yBy:640);t.rotate(byDegrees:24);t.concat()
        color(0x0c1418).setFill();NSBezierPath(roundedRect:CGRect(x:-330,y:-58,width:660,height:116),xRadius:58,yRadius:58).fill()
        color(0xff6a2b).setFill();for i in -1...1{let p=NSBezierPath();let x=Double(i)*62;p.move(to:.init(x:x-30,y:-44));p.line(to:.init(x:x+2,y:-44));p.line(to:.init(x:x+30,y:44));p.line(to:.init(x:x-2,y:44));p.close();p.fill()}
        color(0x73ffdc).setFill();CGRect(x:250,y:-40,width:14,height:80).fill()
        NSGraphicsContext.restoreGraphicsState()
        text("KEEP IT ROLLING",font("Futura-CondensedExtraBold",150),color(0xf3e6cf),120,60,center:false,kern:10)
        grime(r,5000,5,0.16)
    }}
    static let ghost={()->NSImage in art(1024,1024){r in
        color(0x2b3d42).setFill();r.fill()
        text("NIGHT",font("DINCondensed-Bold",330),color(0xd9c9a6),512,620,kern:10)
        text("FERRY",font("DINCondensed-Bold",330),color(0xd9c9a6),512,360,kern:10)
        color(0xe0703a).setFill();CGRect(x:90,y:330,width:844,height:18).fill()
        text("LAST BOAT 23:40",font("HelveticaNeue-Bold",80),color(0xd9c9a6),512,200,kern:6)
        text("PIER 9  •  TIDEWORKS QUAY",font("HelveticaNeue-Bold",46),color(0xd9c9a6),512,110,kern:5)
        grime(r,16000,9,0.28)
    }}
    static let stencil={()->NSImage in art(1024,1024){r in
        NSColor(white:0,alpha:0).setFill();r.fill()
        let c=color(0xd8d3c4)
        text("SLIP",font("DINCondensed-Bold",420),c,512,470,kern:14)
        text("TIDEWORKS QUAY",font("DINCondensed-Bold",120),c,512,350,kern:12)
        c.setFill();for i in 0...2{let x=300.0+Double(i)*150;let p=NSBezierPath();p.move(to:.init(x:x,y:150));p.line(to:.init(x:x+60,y:150));p.line(to:.init(x:x+120,y:320));p.line(to:.init(x:x+60,y:320));p.close();p.fill()}
    }}
    static func poster(_ i:Int)->NSImage{art(512,768){r in
        let pal=[(0xf0e2c6,0x1b2a33,0xff6a2b),(0x16313b,0x73ffdc,0xf0e2c6),(0xff7a3c,0x17181f,0xfff0d8)][i%3]
        color(pal.0).setFill();r.fill();color(pal.2).setFill()
        if i%3==0{NSBezierPath(ovalIn:CGRect(x:76,y:270,width:360,height:360)).fill();color(pal.1).setFill();CGRect(x:0,y:270,width:512,height:180).fill()}
        else if i%3==1{for k in 0..<7{let p=NSBezierPath();p.appendArc(withCenter:.init(x:256,y:300),radius:60+Double(k)*34,startAngle:0,endAngle:180);p.lineWidth=14;color(k%2==0 ? pal.1:pal.2).setStroke();p.stroke()}}
        else{color(pal.1).setFill();for k in 0..<5{let y=280+Double(k)*76;let p=NSBezierPath();p.move(to:.init(x:0,y:y));p.line(to:.init(x:512,y:y+90));p.line(to:.init(x:512,y:y+122));p.line(to:.init(x:0,y:y+32));p.close();p.fill()}}
        text(["OPEN DECK","LOW TIDE JAM","FOUR WHEELS"][i%3],font("DINCondensed-Bold",104),color(pal.1),256,110,kern:2)
        text(["SUNDAYS / PIER 9","SAT 7PM / THE BOATHOUSE","HALFMOON SKATE CO."][i%3],font("HelveticaNeue-Bold",28),color(pal.1),256,64,kern:2)
        grime(r,1500,i+40,0.14)
    }}
    /// A cluster of small leaves on a twig. Alpha cuts the shape.
    static let leaves={()->NSImage in art(512,512){r in
        NSColor(red:0.35,green:0.36,blue:0.10,alpha:0).setFill();r.fill()
        var d=Dice(77)
        for _ in 0..<46{
            let a=Double(d.next())*6.283,q=Double(sqrt(d.next()))*196,x=256+cos(a)*q,y=256+sin(a)*q
            NSGraphicsContext.saveGraphicsState()
            let t=NSAffineTransform();t.translateX(by:x,yBy:y);t.rotate(byRadians:Double(d.next())*6.283);t.concat()
            NSColor(srgbRed:Double(d.range(0.42,0.80)),green:Double(d.range(0.46,0.62)),blue:Double(d.range(0.12,0.24)),alpha:1).setFill()
            let p=NSBezierPath();p.move(to:.init(x:-46,y:0));p.curve(to:.init(x:46,y:0),controlPoint1:.init(x:-18,y:34),controlPoint2:.init(x:22,y:30));p.curve(to:.init(x:-46,y:0),controlPoint1:.init(x:22,y:-30),controlPoint2:.init(x:-18,y:-34));p.fill()
            NSColor(srgbRed:0.35,green:0.36,blue:0.12,alpha:1).setStroke();let l=NSBezierPath();l.move(to:.init(x:-44,y:0));l.line(to:.init(x:40,y:0));l.lineWidth=2;l.stroke()
            NSGraphicsContext.restoreGraphicsState()
        }
    }}
}
