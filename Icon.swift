import Foundation
import CoreGraphics
import ImageIO
let folder=URL(fileURLWithPath:CommandLine.arguments[1])
let space=CGColorSpace(name:CGColorSpace.sRGB)!
func color(_ v:Int,_ a:Double=1)->CGColor {
    CGColor(srgbRed:CGFloat(v>>16)/255,green:CGFloat(v>>8 & 255)/255,blue:CGFloat(v & 255)/255,alpha:a)
}
for size in [16,32,128,256,512] {
  for scale in [1,2] {
    let n=size*scale
    let c=CGContext(data:nil,width:n,height:n,bitsPerComponent:8,bytesPerRow:n*4,space:space,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    let unit=CGFloat(n)/1024
    c.scaleBy(x:unit,y:unit)
    func rect(_ x:Int,_ y:Int,_ w:Int,_ h:Int,_ r:Int)->CGPath {
       CGPath(roundedRect:CGRect(x:x,y:y,width:w,height:h),cornerWidth:CGFloat(r),cornerHeight:CGFloat(r),transform:nil)
    }
    func shape(_ path:CGPath,_ shade:CGColor){c.addPath(path);c.setFillColor(shade);c.fillPath()}
    let rim=rect(100,100,824,824,190)
    c.saveGState()
    c.setShadow(offset:CGSize(width:0,height:-14*unit),blur:26*unit,color:color(0x063b33,0.34))
    shape(rim,color(0x007758));c.restoreGState()
    c.saveGState();c.addPath(rim);c.clip()
    let gradient=CGGradient(colorsSpace:space,colors:[color(0x30bc90),color(0x00624d)] as CFArray,locations:nil)!
    c.drawLinearGradient(gradient,start:CGPoint(x:280,y:914),end:CGPoint(x:740,y:98),options:[]);c.restoreGState()
    c.saveGState();c.setShadow(offset:CGSize(width:0,height:-22*unit),blur:25*unit,color:color(0x003826,0.27))
    shape(rect(217,230,590,530,90),color(0xfdfffd));c.restoreGState()
    shape(rect(217,613,590,35,0),color(0xc3e8db))
    for x in [340,624]{shape(rect(x,691,60,125,30),color(0x046650))}
    c.setStrokeColor(color(0x078368));c.setLineWidth(66);c.setLineCap(.round);c.setLineJoin(.round)
    c.addLines(between:[CGPoint(x:372,y:429),CGPoint(x:473,y:333),CGPoint(x:664,y:517)]);c.strokePath()
    let file=folder.appendingPathComponent("icon_\(size)x\(size)"+(scale==2 ? "@2x":"")+".png")
    let out=CGImageDestinationCreateWithURL(file as CFURL,"public.png" as CFString,1,nil)!
    CGImageDestinationAddImage(out,c.makeImage()!,nil)
    precondition(CGImageDestinationFinalize(out))
  }
}
