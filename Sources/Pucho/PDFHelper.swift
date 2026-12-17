import CoreGraphics
import CoreText
import PDFKit
import SwiftUI
import UniformTypeIdentifiers

enum PDFHelper {
    static func pageImages(for data: Data) -> [NSImage] {
        livePageImages(for: data)
    }

    static func pageImagesSync(for data: Data) -> [NSImage] {
        livePageImages(for: data)
    }

    /// Renders Markdown text into a styled, multi-page A4 PDF (document style).
    static func makePDFData(text: String, title: String) -> Data? {
        let page = CGRect(x: 0, y: 0, width: 595, height: 842)
        let marginX: CGFloat = 64
        let topMargin: CGFloat = 64
        let bottomMargin: CGFloat = 62
        let ink = NSColor(calibratedRed: 0.110, green: 0.102, blue: 0.086, alpha: 1)
        let muted = NSColor(calibratedRed: 0.470, green: 0.445, blue: 0.400, alpha: 1)
        let source = text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? " " : text
        let attributed = styledDocument(source, ink: ink)

        let data = NSMutableData()
        guard let consumer = CGDataConsumer(data: data as CFMutableData) else { return nil }
        var mediaBox = page
        let info: [CFString: Any] = [kCGPDFContextTitle: title, kCGPDFContextCreator: "Pucho"]
        guard let ctx = CGContext(consumer: consumer, mediaBox: &mediaBox, info as CFDictionary) else { return nil }

        let framesetter = CTFramesetterCreateWithAttributedString(attributed)
        let textRect = CGRect(x: marginX, y: bottomMargin, width: page.width - marginX * 2, height: page.height - topMargin - bottomMargin)
        let path = CGPath(rect: textRect, transform: nil)
        let total = attributed.length
        var location = 0
        var pageNumber = 0
        let footerFont = NSFont(name: "AvenirNext-Medium", size: 8.5) ?? NSFont.systemFont(ofSize: 8.5)

        repeat {
            pageNumber += 1
            ctx.beginPDFPage(nil)
            let frame = CTFramesetterCreateFrame(framesetter, CFRange(location: location, length: 0), path, nil)
            CTFrameDraw(frame, ctx)
            let footer = NSAttributedString(string: "Pucho  ·  Page \(pageNumber)", attributes: [.font: footerFont, .foregroundColor: muted])
            let line = CTLineCreateWithAttributedString(footer)
            let width = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
            ctx.textMatrix = .identity
            ctx.textPosition = CGPoint(x: (page.width - width) / 2, y: 30)
            CTLineDraw(line, ctx)
            let visible = CTFrameGetVisibleStringRange(frame)
            ctx.endPDFPage()
            if visible.length == 0 { break }
            location += visible.length
        } while location < total

        ctx.closePDF()
        return data as Data
    }

    private static func styledDocument(_ source: String, ink: NSColor) -> NSAttributedString {
        let text = MathText.clean(source)
        let out = NSMutableAttributedString()
        let h1 = NSFont(name: "AvenirNext-Bold", size: 24) ?? NSFont.boldSystemFont(ofSize: 24)
        let h2 = NSFont(name: "AvenirNext-Bold", size: 15.5) ?? NSFont.boldSystemFont(ofSize: 15.5)
        let h3 = NSFont(name: "AvenirNext-DemiBold", size: 12.5) ?? NSFont.boldSystemFont(ofSize: 12.5)
        let body = NSFont(name: "AvenirNext-Regular", size: 11.5) ?? NSFont.systemFont(ofSize: 11.5)
        let mono = NSFont(name: "Menlo-Regular", size: 9.5) ?? NSFont.monospacedSystemFont(ofSize: 9.5, weight: .regular)
        let codeBackground = NSColor(calibratedRed: 0.965, green: 0.953, blue: 0.929, alpha: 1)
        let ruleColor = NSColor(calibratedRed: 0.886, green: 0.855, blue: 0.808, alpha: 1)
        var hasContent = false

        func style(before: CGFloat, after: CGFloat, line: CGFloat, indent: CGFloat = 0, first: CGFloat? = nil) -> NSParagraphStyle {
            let p = NSMutableParagraphStyle()
            p.paragraphSpacingBefore = before
            p.paragraphSpacing = after
            p.lineSpacing = line
            p.headIndent = indent
            p.firstLineHeadIndent = first ?? indent
            p.tailIndent = 0
            return p
        }

        func boldFont(_ base: NSFont) -> NSFont {
            if let b = NSFont(name: "AvenirNext-Bold", size: base.pointSize) { return b }
            return NSFontManager.shared.convert(base, toHaveTrait: .boldFontMask)
        }

        func appendInline(_ source: String, base: NSFont, paragraph: NSParagraphStyle, color: NSColor = ink) {
            var bold = false
            var code = false
            var buffer = ""
            func flush() {
                guard !buffer.isEmpty else { return }
                let font: NSFont
                if code { font = mono } else { font = bold ? boldFont(base) : base }
                var attrs: [NSAttributedString.Key: Any] = [
                    .font: font,
                    .foregroundColor: color,
                    .paragraphStyle: paragraph
                ]
                if code { attrs[.backgroundColor] = codeBackground }
                out.append(NSAttributedString(string: buffer, attributes: attrs))
                buffer = ""
            }
            var i = source.startIndex
            while i < source.endIndex {
                if source[i...].hasPrefix("**") {
                    flush(); bold.toggle(); i = source.index(i, offsetBy: 2); continue
                }
                if source[i] == "`" {
                    flush(); code.toggle(); i = source.index(after: i); continue
                }
                buffer.append(source[i]); i = source.index(after: i)
            }
            flush()
        }

        func appendLine(_ text: String, before: CGFloat, after: CGFloat, lineSpacing: CGFloat, indent: CGFloat = 0, first: CGFloat? = nil, base: NSFont) {
            let p = style(before: hasContent ? before : 0, after: after, line: lineSpacing, indent: indent, first: first)
            appendInline(text, base: base, paragraph: p)
            out.append(NSAttributedString(string: "\n", attributes: [.font: base, .paragraphStyle: p, .foregroundColor: ink]))
            hasContent = true
        }

        func parseNumbered(_ line: String) -> (String, String)? {
            guard let dot = line.firstIndex(of: "."), dot > line.startIndex else { return nil }
            let number = String(line[line.startIndex..<dot])
            guard number.allSatisfy(\.isNumber), number.count <= 3 else { return nil }
            let rest = line.index(after: dot)
            guard rest < line.endIndex, line[rest] == " " else { return nil }
            return (number + ".", String(line[line.index(after: rest)...]))
        }

        var codeLines: [String] = []
        var inCode = false
        for raw in text.components(separatedBy: "\n") {
            let trimmed = raw.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("```") {
                if inCode {
                    for (idx, codeLine) in codeLines.enumerated() {
                        let p = style(before: idx == 0 ? 8 : 0, after: idx == codeLines.count - 1 ? 10 : 0, line: 2, indent: 10, first: 10)
                        var attrs: [NSAttributedString.Key: Any] = [
                            .font: mono,
                            .foregroundColor: ink,
                            .paragraphStyle: p,
                            .backgroundColor: codeBackground
                        ]
                        let str = codeLine.isEmpty ? " " : codeLine
                        out.append(NSAttributedString(string: str + "\n", attributes: attrs))
                        attrs.removeAll()
                    }
                    if codeLines.isEmpty {
                        out.append(NSAttributedString(string: " \n", attributes: [.font: mono, .paragraphStyle: style(before: 8, after: 10, line: 2, indent: 10)]))
                    }
                    codeLines = []
                    inCode = false
                    hasContent = true
                } else {
                    inCode = true
                }
                continue
            }
            if inCode {
                codeLines.append(raw)
                continue
            }
            if trimmed.isEmpty { continue }
            if trimmed == "---" || trimmed == "***" {
                let p = style(before: 10, after: 10, line: 0)
                out.append(NSAttributedString(string: "────────────────────────────────────────────────\n", attributes: [.font: body, .foregroundColor: ruleColor, .paragraphStyle: p]))
                hasContent = true
                continue
            }
            if trimmed.hasPrefix("### ") {
                appendLine(String(trimmed.dropFirst(4)), before: 12, after: 4, lineSpacing: 3, base: h3)
            } else if trimmed.hasPrefix("## ") {
                appendLine(String(trimmed.dropFirst(3)), before: 16, after: 6, lineSpacing: 3, base: h2)
            } else if trimmed.hasPrefix("# ") {
                appendLine(String(trimmed.dropFirst(2)), before: 0, after: 10, lineSpacing: 3, base: h1)
            } else if trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") || trimmed.hasPrefix("• ") {
                let p = style(before: hasContent ? 2 : 0, after: 4, line: 4, indent: 18, first: 0)
                appendInline("•  ", base: body, paragraph: p)
                appendInline(String(trimmed.dropFirst(2)), base: body, paragraph: p)
                out.append(NSAttributedString(string: "\n", attributes: [.font: body, .paragraphStyle: p, .foregroundColor: ink]))
                hasContent = true
            } else if let (number, rest) = parseNumbered(trimmed) {
                let p = style(before: hasContent ? 2 : 0, after: 4, line: 4, indent: 22, first: 0)
                appendInline(number + "  ", base: body, paragraph: p)
                appendInline(rest, base: body, paragraph: p)
                out.append(NSAttributedString(string: "\n", attributes: [.font: body, .paragraphStyle: p, .foregroundColor: ink]))
                hasContent = true
            } else {
                appendLine(trimmed, before: 4, after: 7, lineSpacing: 4.5, base: body)
            }
        }
        if inCode && !codeLines.isEmpty {
            for codeLine in codeLines {
                let p = style(before: 8, after: 10, line: 2, indent: 10, first: 10)
                out.append(NSAttributedString(string: (codeLine.isEmpty ? " " : codeLine) + "\n", attributes: [.font: mono, .foregroundColor: ink, .paragraphStyle: p, .backgroundColor: codeBackground]))
            }
        }
        if out.length == 0 {
            let p = style(before: 0, after: 0, line: 4.5)
            out.append(NSAttributedString(string: " \n", attributes: [.font: body, .foregroundColor: ink, .paragraphStyle: p]))
        }
        return out
    }
}

private func livePageImages(for data: Data) -> [NSImage] {
    guard let doc = PDFDocument(data: data) else { return [] }
    let count = doc.pageCount
    guard count > 0 else { return [] }

    var out: [NSImage] = []
    out.reserveCapacity(count)

    for i in 0..<count {
        guard let page = doc.page(at: i) else { continue }
        let box = page.bounds(for: .mediaBox)
        let scale: CGFloat = 150 / CGFloat(max(1, min(box.width, box.height)))
        let size = CGSize(width: box.width * scale, height: box.height * scale)

        guard let cgImage = renderPage(page, box: box, scale: scale, size: size) else { continue }

        let rep = NSBitmapImageRep(cgImage: cgImage)
        rep.size = size
        let img = NSImage()
        img.addRepresentation(rep)
        out.append(img)
    }
    return out
}

private func renderPage(_ page: PDFPage, box: CGRect, scale: CGFloat, size: CGSize) -> CGImage? {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    var image: CGImage?
    var context: CGContext?
    context = CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0, space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    if let ctx = context {
        ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        ctx.fill(CGRect(origin: .zero, size: size))
        ctx.translateBy(x: 0, y: size.height)
        ctx.scaleBy(x: scale, y: -scale)
        page.draw(with: .mediaBox, to: ctx)
        image = ctx.makeImage()
    }
    return image
}
