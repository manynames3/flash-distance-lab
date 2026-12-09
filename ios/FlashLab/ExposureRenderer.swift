import CoreGraphics
import UIKit

/// Re-exposes the studio photo pixel by pixel: her pixels get her exposure, everything else gets the wall's.
/// Blown highlights on her get camera-style stripes.
final class ExposureRenderer {
    static let shared = ExposureRenderer()

    let width = 1200, height = 675
    private var linear: [Float] = []   // RGB, linear light
    private var mask: [Float] = []     // 1 = her (and the stool)
    private var maskCount = 1
    private var out: [UInt8] = []
    private let encode: [UInt8]
    private var cacheKey: (Float, Float)?
    private var cache: (CGImage, Double)?

    private init() {
        encode = (0...4096).map { i in
            let l = Double(i) / 4096
            let s = l <= 0.0031308 ? 12.92 * l : 1.055 * pow(l, 1 / 2.4) - 0.055
            return UInt8(max(0, min(255, (255 * s).rounded())))
        }
        guard let photo = Self.pixels(named: "studio", ext: "jpg", width: width, height: height),
              let matte = Self.pixels(named: "subject-mask", ext: "png", width: width, height: height) else { return }
        let decode: [Float] = (0..<256).map { i in
            let c = Double(i) / 255
            return Float(c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4))
        }
        let n = width * height
        linear = [Float](repeating: 0, count: n * 3)
        mask = [Float](repeating: 0, count: n)
        var count = 0
        for i in 0..<n {
            linear[i * 3] = decode[Int(photo[i * 4])]
            linear[i * 3 + 1] = decode[Int(photo[i * 4 + 1])]
            linear[i * 3 + 2] = decode[Int(photo[i * 4 + 2])]
            mask[i] = Float(matte[i * 4]) / 255
            if mask[i] > 0.5 { count += 1 }
        }
        maskCount = max(count, 1)
        out = [UInt8](repeating: 255, count: n * 4)
    }

    /// Returns the exposed photo and the share of her pixels that are clipping.
    func render(subjectGain gs: Float, wallGain gw: Float) -> (CGImage, Double)? {
        if let key = cacheKey, key == (gs, gw), let cache { return cache }
        guard !linear.isEmpty else { return nil }
        let w = width, n = width * height
        var clipped = 0
        linear.withUnsafeBufferPointer { lin in
            mask.withUnsafeBufferPointer { mk in
                encode.withUnsafeBufferPointer { enc in
                    out.withUnsafeMutableBufferPointer { o in
                        for i in 0..<n {
                            let m = mk[i], g = m * gs + (1 - m) * gw
                            let r = lin[i * 3] * g, gg = lin[i * 3 + 1] * g, b = lin[i * 3 + 2] * g
                            let j = i * 4
                            if m > 0.5 && (r > 0.985 || gg > 0.985 || b > 0.985) {
                                clipped += 1
                                if (i % w + i / w) % 18 < 7 { o[j] = 24; o[j + 1] = 24; o[j + 2] = 24; continue }
                            }
                            o[j] = enc[r >= 1 ? 4096 : Int(r * 4096)]
                            o[j + 1] = enc[gg >= 1 ? 4096 : Int(gg * 4096)]
                            o[j + 2] = enc[b >= 1 ? 4096 : Int(b * 4096)]
                        }
                    }
                }
            }
        }
        guard let provider = CGDataProvider(data: Data(out) as CFData),
              let image = CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
                                  provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent) else { return nil }
        let result = (image, Double(clipped) / Double(maskCount))
        cacheKey = (gs, gw); cache = result
        return result
    }

    private static func pixels(named name: String, ext: String, width: Int, height: Int) -> [UInt8]? {
        guard let url = Bundle.main.url(forResource: name, withExtension: ext),
              let image = UIImage(contentsOfFile: url.path)?.cgImage else { return nil }
        var buffer = [UInt8](repeating: 0, count: width * height * 4)
        let ok = buffer.withUnsafeMutableBytes { raw -> Bool in
            guard let ctx = CGContext(data: raw.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return false }
            ctx.interpolationQuality = .high
            ctx.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        return ok ? buffer : nil
    }
}
