// Rewrites PNGs without an alpha channel, at the same pixel size, because App Store
// Connect rejects screenshots with alpha (simulator screenshots have it).
//
//   swift scripts/no-alpha.swift in.png out.png [in2.png out2.png ...]
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let args = Array(CommandLine.arguments.dropFirst())
guard !args.isEmpty, args.count % 2 == 0 else {
    FileHandle.standardError.write("usage: no-alpha.swift in.png out.png [...]\n".data(using: .utf8)!)
    exit(1)
}
for i in stride(from: 0, to: args.count, by: 2) {
    let src = URL(fileURLWithPath: args[i]), dst = URL(fileURLWithPath: args[i + 1])
    guard let source = CGImageSourceCreateWithURL(src as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
          let ctx = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8,
                              bytesPerRow: 0, space: image.colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB)!,
                              bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else {
        fatalError("can't read \(src.path)")
    }
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    ctx.fill(CGRect(x: 0, y: 0, width: image.width, height: image.height))
    ctx.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    guard let flat = ctx.makeImage(),
          let out = CGImageDestinationCreateWithURL(dst as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        fatalError("can't write \(dst.path)")
    }
    CGImageDestinationAddImage(out, flat, nil)
    guard CGImageDestinationFinalize(out) else { fatalError("can't write \(dst.path)") }
    print(dst.path)
}
