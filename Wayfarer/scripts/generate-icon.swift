import AppKit
import Foundation
let size = 1024
let colorSpace = CGColorSpaceCreateDeviceRGB()
let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4, space: colorSpace, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
let background = CGGradient(colorsSpace: colorSpace, colors: [CGColor(red: 0.025, green: 0.20, blue: 0.24, alpha: 1), CGColor(red: 0.04, green: 0.45, blue: 0.40, alpha: 1)] as CFArray, locations: [0, 1])!
context.drawLinearGradient(background, start: CGPoint(x: 0, y: 1024), end: CGPoint(x: 1024, y: 0), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
context.setStrokeColor(CGColor(red: 0.12, green: 0.46, blue: 0.49, alpha: 1))
context.setLineWidth(4)
for radius in [365.0, 270.0] { context.strokeEllipse(in: CGRect(x: 512-radius, y: 512-radius, width: radius*2, height: radius*2)) }
context.setStrokeColor(CGColor(red: 0.36, green: 0.74, blue: 0.71, alpha: 1))
context.setLineWidth(8)
for (a,b) in [(CGPoint(x: 512,y: 111),CGPoint(x: 512,y: 178)),(CGPoint(x: 512,y: 846),CGPoint(x: 512,y: 913)),(CGPoint(x: 111,y: 512),CGPoint(x: 178,y: 512)),(CGPoint(x: 846,y: 512),CGPoint(x: 913,y: 512))] { context.move(to:a);context.addLine(to:b);context.strokePath() }
func polygon(_ vertices: [CGPoint], fill: CGColor) {
 context.beginPath(); context.move(to:vertices[0]); for p in vertices.dropFirst(){context.addLine(to:p)};context.closePath();context.setFillColor(fill);context.fillPath()
}
let tip=CGPoint(x:741,y:761), left=CGPoint(x:283,y:599), fold=CGPoint(x:489,y:481), bottom=CGPoint(x:607,y:275)
context.saveGState()
context.setShadow(offset: CGSize(width:0,height:-20), blur:22, color:CGColor(gray:0,alpha:0.35))
polygon([tip,left,fold,bottom],fill:CGColor(red:0.94,green:1,blue:0.96,alpha:1))
context.restoreGState()
polygon([tip,fold,bottom],fill:CGColor(red:0.45,green:0.88,blue:0.78,alpha:1))
context.move(to:tip);context.addLine(to:fold);context.setStrokeColor(CGColor(gray:1,alpha:1));context.setLineWidth(6);context.strokePath()
let image = context.makeImage()!
let bitmap = NSBitmapImageRep(cgImage:image)
let png = bitmap.representation(using:.png, properties:[:])!
let output=URL(fileURLWithPath:CommandLine.arguments.dropFirst().first ?? "App/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png")
try png.write(to:output)
print(output.path)
