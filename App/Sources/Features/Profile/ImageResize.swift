import UIKit

extension UIImage {
    /// A JPEG whose longest side is at most `maxSide` pixels. Redrawing also drops the location metadata.
    func resizedJPEG(maxSide: CGFloat = 512) -> Data? {
        let pixels = CGSize(width: size.width * scale, height: size.height * scale)
        let ratio = min(1, maxSide / max(pixels.width, pixels.height))
        let target = CGSize(width: (pixels.width * ratio).rounded(), height: (pixels.height * ratio).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: target, format: format).jpegData(withCompressionQuality: 0.8) { _ in
            draw(in: CGRect(origin: .zero, size: target))
        }
    }
}
