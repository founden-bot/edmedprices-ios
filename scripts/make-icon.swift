// Draws the App Store icon (1024 px, opaque, full bleed: iOS rounds the corners itself) from the brand mark of edmedprices.com
// (apps/app/public/brand/icon.svg): the flexed arm, in white on the brand blue, on the mark's own 64-unit grid.
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let size = 1024
let k: CGFloat = 1.02 // centred with the margin a home-screen icon needs
let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
ctx.setFillColor(CGColor(srgbRed: 0x17 / 255, green: 0x69 / 255, blue: 0xE8 / 255, alpha: 1))
ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))
// The 64-unit grid, origin top-left, scaled about its centre.
ctx.translateBy(x: CGFloat(size) / 2, y: CGFloat(size) / 2)
ctx.scaleBy(x: CGFloat(size) / 64 * k, y: -CGFloat(size) / 64 * k)
ctx.translateBy(x: -32, y: -32)

func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
let mark = CGMutablePath()
mark.move(to: p(12, 46.23))
mark.addLine(to: p(20.52, 12.13))
mark.addLine(to: p(32.33, 14.1))
mark.addLine(to: p(30.36, 21.31))
mark.addLine(to: p(26.21, 21.31))
mark.addLine(to: p(26.21, 36.83))
mark.addLine(to: p(28.39, 36.83))
mark.addCurve(to: p(45.44, 28.74), control1: p(31.67, 30.49), control2: p(39.32, 26.99))
mark.addCurve(to: p(46.75, 48.85), control1: p(53.22, 30.96), control2: p(54.62, 44.04))
mark.addCurve(to: p(12, 46.23), control1: p(40.78, 52.5), control2: p(24.24, 54.1))
mark.closeSubpath()
ctx.addPath(mark)
ctx.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
ctx.fillPath()

let out = URL(fileURLWithPath: CommandLine.arguments[1])
let dest = CGImageDestinationCreateWithURL(out as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
precondition(CGImageDestinationFinalize(dest), "could not write \(out.path)")
print("wrote \(out.path)")
