import AppKit
import Foundation

guard CommandLine.arguments.count == 2 else {
    fputs("Usage: make_icon.swift <output-icns-path>\n", stderr)
    exit(1)
}

let outputURL = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: outputURL.deletingLastPathComponent(), withIntermediateDirectories: true)

func renderPNG(size: Int) -> Data? {
    let cgSize = CGFloat(size)
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: size,
        pixelsHigh: size,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .calibratedRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else {
        return nil
    }
    rep.size = NSSize(width: cgSize, height: cgSize)

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let rect = NSRect(x: 0, y: 0, width: cgSize, height: cgSize)
    let inset = cgSize * 0.08
    let bgRect = rect.insetBy(dx: inset, dy: inset)
    let radius = cgSize * 0.22

    let path = NSBezierPath(roundedRect: bgRect, xRadius: radius, yRadius: radius)
    if let gradient = NSGradient(
        starting: NSColor(calibratedRed: 0.16, green: 0.52, blue: 0.98, alpha: 1.0),
        ending: NSColor(calibratedRed: 0.09, green: 0.30, blue: 0.80, alpha: 1.0)
    ) {
        gradient.draw(in: path, angle: -90)
    }

    NSColor.white.withAlphaComponent(0.22).setStroke()
    path.lineWidth = max(1, cgSize * 0.015)
    path.stroke()

    if let symbol = NSImage(systemSymbolName: "doc.on.clipboard.fill", accessibilityDescription: nil) {
        let config = NSImage.SymbolConfiguration(pointSize: cgSize * 0.44, weight: .semibold)
            .applying(NSImage.SymbolConfiguration(paletteColors: [.white]))
        if let configured = symbol.withSymbolConfiguration(config) {
            let symbolSize = configured.size
            let drawRect = NSRect(
                x: (cgSize - symbolSize.width) / 2,
                y: (cgSize - symbolSize.height) / 2,
                width: symbolSize.width,
                height: symbolSize.height
            )
            configured.draw(in: drawRect)
        }
    }

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

func appendUInt32BE(_ value: UInt32, to data: inout Data) {
    var big = value.bigEndian
    withUnsafeBytes(of: &big) { data.append(contentsOf: $0) }
}

let chunks: [(String, Int)] = [
    ("icp4", 16),
    ("ic11", 32),
    ("icp5", 32),
    ("ic12", 64),
    ("icp6", 64),
    ("ic07", 128),
    ("ic13", 256),
    ("ic08", 256),
    ("ic14", 512),
    ("ic09", 512),
    ("ic10", 1024)
]

var body = Data()
for (fourCC, pixels) in chunks {
    guard let png = renderPNG(size: pixels) else {
        fputs("Failed to render \(pixels)x\(pixels) PNG\n", stderr)
        exit(1)
    }
    body.append(contentsOf: fourCC.utf8)
    appendUInt32BE(UInt32(8 + png.count), to: &body)
    body.append(png)
}

var icns = Data()
icns.append(contentsOf: "icns".utf8)
appendUInt32BE(UInt32(8 + body.count), to: &icns)
icns.append(body)

try icns.write(to: outputURL, options: [.atomic])
