// Lays out every real frame of a recording in one image, with timestamps.
// A simulator recording has a variable frame rate, so sampling at a fixed rate hides jumps.
// Usage: swift frames.swift <video> <out.png> [start s] [end s] [columns] [longest frame side]
import AppKit
import AVFoundation

let arguments = CommandLine.arguments
guard arguments.count > 2 else { fatalError("usage: frames.swift <video> <out.png> [start] [end] [columns] [side]") }
func number(_ index: Int, _ fallback: Double) -> Double {
    arguments.count > index ? Double(arguments[index]) ?? fallback : fallback
}
let start = number(3, 0), end = number(4, 3600), columns = Int(number(5, 12)), side = number(6, 300)

let asset = AVURLAsset(url: URL(fileURLWithPath: arguments[1]))
guard let track = try await asset.loadTracks(withMediaType: .video).first else { fatalError("no video track") }
let reader = try AVAssetReader(asset: asset)
let output = AVAssetReaderTrackOutput(track: track, outputSettings: [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
])
reader.add(output)
reader.startReading()

let renderer = CIContext()
var frames: [(time: Double, image: CGImage)] = []
while let sample = output.copyNextSampleBuffer() {
    let time = CMSampleBufferGetPresentationTimeStamp(sample).seconds
    guard time >= start, time <= end, let pixels = CMSampleBufferGetImageBuffer(sample) else { continue }
    let full = CIImage(cvPixelBuffer: pixels)
    let scale = side / max(full.extent.width, full.extent.height)
    let small = full.transformed(by: .init(scaleX: scale, y: scale))
    if let image = renderer.createCGImage(small, from: small.extent.integral) { frames.append((time, image)) }
}
guard let first = frames.first?.image else { fatalError("no frames in that range") }

let cell = CGSize(width: first.width + 4, height: first.height + 16)
let rows = (frames.count + columns - 1) / columns
let sheet = CGContext(data: nil, width: Int(cell.width) * columns, height: Int(cell.height) * rows,
                      bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
NSGraphicsContext.current = NSGraphicsContext(cgContext: sheet, flipped: false)
for (index, frame) in frames.enumerated() {
    let x = CGFloat(index % columns) * cell.width
    let y = CGFloat(rows - 1 - index / columns) * cell.height
    sheet.draw(frame.image, in: CGRect(x: x, y: y, width: CGFloat(first.width), height: CGFloat(first.height)))
    (String(format: "%.3f", frame.time) as NSString).draw(
        at: NSPoint(x: x + 2, y: y + CGFloat(first.height) + 1),
        withAttributes: [.foregroundColor: NSColor.yellow, .font: NSFont.systemFont(ofSize: 12)])
}
let png = NSBitmapImageRep(cgImage: sheet.makeImage()!).representation(using: .png, properties: [:])!
try png.write(to: URL(fileURLWithPath: arguments[2]))
print("\(frames.count) frames")
