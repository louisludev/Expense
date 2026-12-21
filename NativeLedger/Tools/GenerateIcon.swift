import AppKit

let output = CommandLine.arguments[1]
func drawIcon(mac: Bool) -> Data {
    let size = 1024
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let canvas = NSRect(x: 0, y: 0, width: 1024, height: 1024)
    let shape = mac
        ? NSBezierPath(roundedRect: canvas.insetBy(dx: 62, dy: 62), xRadius: 205, yRadius: 205)
        : NSBezierPath(rect: canvas)
    NSGraphicsContext.saveGraphicsState()
    shape.addClip()
    NSGradient(starting: NSColor(srgbRed: 0.10, green: 0.52, blue: 0.39, alpha: 1),
               ending: NSColor(srgbRed: 0.035, green: 0.25, blue: 0.21, alpha: 1))!
        .draw(in: canvas, angle: -55)
    let border = NSBezierPath(roundedRect: NSRect(x: 252, y: 218, width: 520, height: 588),
                              xRadius: 94, yRadius: 94)
    NSColor(srgbRed: 0.66, green: 0.90, blue: 0.76, alpha: 0.75).setStroke()
    border.lineWidth = 18
    border.stroke()
    let symbol = "$" as NSString
    let attributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 365, weight: .heavy),
        .foregroundColor: NSColor(srgbRed: 0.95, green: 1, blue: 0.94, alpha: 1)
    ]
    let bounds = symbol.size(withAttributes: attributes)
    symbol.draw(at: NSPoint(x: (1024 - bounds.width) / 2, y: (1024 - bounds.height) / 2 + 5),
                withAttributes: attributes)
    NSGraphicsContext.restoreGraphicsState()
    NSGraphicsContext.restoreGraphicsState()
    if !mac {
        let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
            bytesPerRow: size * 4, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        context.draw(bitmap.cgImage!, in: CGRect(x: 0, y: 0, width: size, height: size))
        return NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
    }
    return bitmap.representation(using: .png, properties: [:])!
}
try drawIcon(mac: false).write(to: URL(fileURLWithPath: output + "/ios-1024.png"))
try drawIcon(mac: true).write(to: URL(fileURLWithPath: output + "/mac-1024.png"))
