// Turns a screen recording of the iPhone simulator into one picture: the top of the screen, ten times a second.
import AVFoundation
import AppKit

let video = AVURLAsset(url: URL(fileURLWithPath: CommandLine.arguments[1]))
let seconds = try await video.load(.duration).seconds
let frames = AVAssetImageGenerator(asset: video)
frames.requestedTimeToleranceBefore = .zero
frames.requestedTimeToleranceAfter = .zero
let (columns, width, height, count) = (6, 400, 140, min(96, Int(seconds * 10)))
let rows = (count + columns - 1) / columns
let sheet = CGContext(
    data: nil, width: columns * width, height: rows * height, bitsPerComponent: 8, bytesPerRow: 0,
    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
sheet.interpolationQuality = .high
// The end of the film, which is where the island opens.
let start = max(0, seconds - Double(count) / 10)
for index in 0..<count {
    guard let frame = try? await frames.image(at: CMTime(seconds: start + Double(index) / 10, preferredTimescale: 600)).image,
        let top = frame.cropping(to: CGRect(x: 0, y: 0, width: frame.width, height: frame.width * height / width))
    else { continue }
    sheet.draw(top, in: CGRect(
        x: index % columns * width, y: (rows - 1 - index / columns) * height, width: width - 4, height: height - 4))
}
let picture = NSBitmapImageRep(cgImage: sheet.makeImage()!)
try picture.representation(using: .jpeg, properties: [.compressionFactor: 0.7])!.write(to: URL(fileURLWithPath: CommandLine.arguments[2]))
