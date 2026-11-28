import AppKit
import CoreImage.CIFilterBuiltins
import EZControlCore

enum QRCode {
    /// QR code with `color` modules on white. Royal blue on white keeps plenty of contrast for scanning.
    static func image(for string: String, size: CGFloat, color: BrandColor = Palette.black) -> NSImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }
        let tint = CIFilter.falseColor()
        tint.inputImage = output
        tint.color0 = CIColor(red: color.red, green: color.green, blue: color.blue)
        tint.color1 = CIColor(red: 1, green: 1, blue: 1)
        guard let colored = tint.outputImage else { return nil }
        let scaled = colored.transformed(by: CGAffineTransform(scaleX: 10, y: 10))
        guard let cg = CIContext().createCGImage(scaled, from: scaled.extent) else { return nil }
        return NSImage(cgImage: cg, size: NSSize(width: size, height: size))
    }
}
