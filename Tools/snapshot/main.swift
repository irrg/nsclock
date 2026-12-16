// Renders the clock to a PNG without installing the screen saver.
//
//   snapshot <out.png> <width> <height> <HH:MM:SS[.fff]> [noframe] [logo] [inverted]
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let args = CommandLine.arguments
guard args.count >= 5,
      let width = Int(args[2]), let height = Int(args[3]) else {
    FileHandle.standardError.write("usage: snapshot out.png width height HH:MM:SS [noframe] [logo] [inverted]\n".data(using: .utf8)!)
    exit(2)
}

let parts = args[4].split(separator: ":").compactMap { Double($0) }
var cal = Calendar(identifier: .gregorian)
cal.timeZone = TimeZone(identifier: "UTC")!
var comps = DateComponents(year: 2026, month: 1, day: 1,
                           hour: Int(parts[0]), minute: Int(parts[1]), second: Int(parts[2]))
comps.nanosecond = Int((parts[2] - floor(parts[2])) * 1e9)
let date = cal.date(from: comps)!

let flags = Set(args.dropFirst(5))
let style = ClockStyle(showFrame: !flags.contains("noframe"),
                       showLogo: flags.contains("logo"),
                       inverted: flags.contains("inverted"))

let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpace(name: CGColorSpace.sRGB)!,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
let angles = ClockTime.angles(at: date, mode: .stopToGo, calendar: cal)
ClockRenderer.draw(in: ctx, bounds: CGRect(x: 0, y: 0, width: width, height: height),
                   angles: angles, style: style)

let url = URL(fileURLWithPath: args[1])
let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
CGImageDestinationFinalize(dest)
