// Makes ツギハ_QRコード.png: a QR code for the game's address with the title and address under it.
// Run: swift tools/make_qr.swift   (uses only macOS's own CoreImage, nothing to install)
import AppKit
import CoreImage

let url = "https://mugyu-kobo.github.io/tsugiha/"
let out = URL(fileURLWithPath: "ツギハ_QRコード.png")
let W = 574, H = 724, quiet = 56            // same size as the earlier image
let ink = NSColor(srgbRed: 0x1d / 255, green: 0x25 / 255, blue: 0x2f / 255, alpha: 1)
let green = NSColor(srgbRed: 0x1f / 255, green: 0x7a / 255, blue: 0x5a / 255, alpha: 1)
let gray = NSColor(srgbRed: 0x5f / 255, green: 0x68 / 255, blue: 0x72 / 255, alpha: 1)

// the QR modules, read one by one so they can be drawn as sharp squares
let f = CIFilter(name: "CIQRCodeGenerator")!
f.setValue(url.data(using: .utf8), forKey: "inputMessage")
f.setValue("M", forKey: "inputCorrectionLevel")
let qr = f.outputImage!
let n = Int(qr.extent.width)                // includes CoreImage's own 1-module margin
let rep = NSBitmapImageRep(ciImage: qr)

let img = NSImage(size: NSSize(width: W, height: H))
img.lockFocus()
NSColor.white.setFill(); NSRect(x: 0, y: 0, width: W, height: H).fill()
let size = W - quiet * 2, cell = CGFloat(size) / CGFloat(n - 2)
let top = CGFloat(H - quiet)
ink.setFill()
for y in 1..<(n - 1) { for x in 1..<(n - 1) {
    if let c = rep.colorAt(x: x, y: y), c.brightnessComponent < 0.5 {
        NSRect(x: CGFloat(quiet) + CGFloat(x - 1) * cell, y: top - CGFloat(y) * cell, width: cell + 0.5, height: cell + 0.5).fill()
    }
}}
func text(_ s: String, _ font: NSFont, _ color: NSColor, _ y: CGFloat) {
    let p = NSMutableParagraphStyle(); p.alignment = .center
    let a = NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: color, .paragraphStyle: p])
    a.draw(in: NSRect(x: 0, y: y, width: CGFloat(W), height: a.size().height))
}
text("ツギハ？", NSFont(name: "HiraginoSans-W7", size: 40) ?? .boldSystemFont(ofSize: 40), green, 110)
text("iPhoneのカメラで読み取ってください", NSFont(name: "HiraginoSans-W3", size: 20) ?? .systemFont(ofSize: 20), gray, 62)
text(url, NSFont(name: "HiraginoSans-W3", size: 21) ?? .systemFont(ofSize: 21), gray, 22)
img.unlockFocus()

let bmp = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! bmp.representation(using: .png, properties: [:])!.write(to: out)

// check: read the finished picture back the way a camera would
let check = CIImage(contentsOf: out)!
let found = CIDetector(ofType: CIDetectorTypeQRCode, context: nil, options: [CIDetectorAccuracy: CIDetectorAccuracyHigh])!
    .features(in: check).compactMap { ($0 as? CIQRCodeFeature)?.messageString }
print("wrote", out.path, "| reads as:", found.first ?? "NOTHING")
