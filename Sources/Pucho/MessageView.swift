import AppKit
import SwiftUI
import UniformTypeIdentifiers

final class CopyState: ObservableObject {
    @Published var copied = false
    @Published var saved = false
}

private enum MessageBlock {
    case heading(String, Int)
    case bullet(String)
    case numbered(String, String)
    case paragraph(String)
    case code(String)
}

struct FormattedMessageText: View {
    let content: String

    private var blocks: [MessageBlock] {
        let cleaned = MathText.clean(content)
        var out: [MessageBlock] = []
        var codeLines: [String] = []
        var inCode = false
        for raw in cleaned.components(separatedBy: "\n") {
            let trimmed = raw.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("```") {
                if inCode {
                    out.append(.code(codeLines.joined(separator: "\n")))
                    codeLines = []
                    inCode = false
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
            if trimmed == "---" || trimmed == "***" { continue }
            if trimmed.hasPrefix("### ") {
                out.append(.heading(String(trimmed.dropFirst(4)), 3))
            } else if trimmed.hasPrefix("## ") {
                out.append(.heading(String(trimmed.dropFirst(3)), 2))
            } else if trimmed.hasPrefix("# ") {
                out.append(.heading(String(trimmed.dropFirst(2)), 1))
            } else if trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") || trimmed.hasPrefix("• ") {
                out.append(.bullet(String(trimmed.dropFirst(2))))
            } else if let numbered = parseNumbered(trimmed) {
                out.append(.numbered(numbered.0, numbered.1))
            } else {
                out.append(.paragraph(trimmed))
            }
        }
        if inCode {
            out.append(.code(codeLines.joined(separator: "\n")))
        }
        return out
    }

    private func parseNumbered(_ line: String) -> (String, String)? {
        guard let dot = line.firstIndex(of: "."), dot > line.startIndex else { return nil }
        let number = String(line[line.startIndex..<dot])
        guard number.allSatisfy(\.isNumber), number.count <= 3 else { return nil }
        let rest = line.index(after: dot)
        guard rest < line.endIndex, line[rest] == " " else { return nil }
        return (number + ".", String(line[line.index(after: rest)...]))
    }

    private func inline(_ text: String, size: CGFloat, weight: Font.Weight = .regular) -> Text {
        var result = Text("")
        var bold = false
        var mono = false
        var buffer = ""
        func flush() {
            guard !buffer.isEmpty else { return }
            let piece: Text
            if mono {
                piece = Text(buffer).font(.system(size: size - 1.5, weight: bold ? .bold : weight, design: .monospaced))
            } else {
                piece = Text(buffer).font(.pucho(size, bold ? .bold : weight))
            }
            result = result + piece
            buffer = ""
        }
        var i = text.startIndex
        while i < text.endIndex {
            if text[i...].hasPrefix("**") {
                flush()
                bold.toggle()
                i = text.index(i, offsetBy: 2)
                continue
            }
            if text[i] == "`" {
                flush()
                mono.toggle()
                i = text.index(after: i)
                continue
            }
            buffer.append(text[i])
            i = text.index(after: i)
        }
        flush()
        return result
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                switch block {
                case .heading(let text, let level):
                    inline(text, size: level == 1 ? 19 : (level == 2 ? 15.5 : 14.5), weight: .bold)
                        .foregroundStyle(Color.Ink)
                        .textSelection(.enabled)
                        .padding(.top, 2)
                case .bullet(let text):
                    HStack(alignment: .firstTextBaseline, spacing: 7) {
                        Text("•")
                            .font(.pucho(14.5, .bold))
                            .foregroundStyle(Color.Ink)
                        inline(text, size: 14.5)
                            .foregroundStyle(Color.Ink)
                            .textSelection(.enabled)
                            .lineSpacing(3)
                    }
                    .padding(.leading, 2)
                case .numbered(let number, let text):
                    HStack(alignment: .firstTextBaseline, spacing: 7) {
                        Text(number)
                            .font(.pucho(14.5, .bold))
                            .foregroundStyle(Color.Ink)
                        inline(text, size: 14.5)
                            .foregroundStyle(Color.Ink)
                            .textSelection(.enabled)
                            .lineSpacing(3)
                    }
                    .padding(.leading, 2)
                case .paragraph(let text):
                    inline(text, size: 14.5)
                        .foregroundStyle(Color.Ink)
                        .textSelection(.enabled)
                        .lineSpacing(4)
                case .code(let text):
                    ScrollView(.horizontal, showsIndicators: false) {
                        Text(text)
                            .font(.system(size: 12.5, design: .monospaced))
                            .foregroundStyle(Color.Ink)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: true, vertical: true)
                            .padding(12)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.Chip)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
    }
}

struct MessageView: View {
    let message: Message
    @StateObject private var pop = PopState()
    @StateObject private var copy = CopyState()

    private var isUser: Bool { message.role == .user }

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            if isUser { Spacer(minLength: 60) } else { RobotView(size: 28) }

            VStack(alignment: isUser ? .trailing : .leading, spacing: 4) {
                VStack(alignment: .leading, spacing: 8) {
                    if !message.content.isEmpty {
                        if isUser {
                            Text(message.content)
                                .font(.pucho(14.5))
                                .foregroundStyle(Color(hex: "FBF8F2"))
                                .textSelection(.enabled)
                                .lineSpacing(4)
                        } else {
                            FormattedMessageText(content: message.content)
                        }
                    }
                    ForEach(message.attachments) { att in
                        attachmentView(att)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .background(isUser ? Color.UserBubble : Color.AssistantBubble)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(isUser ? Color.clear : Color.Hairline, lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.06), radius: 6, y: 3)
                .contextMenu {
                    Button {
                        copyToPasteboard()
                    } label: {
                        Label("Copy", systemImage: "doc.on.doc")
                    }
                }

                if !isUser && !message.content.isEmpty {
                    HStack(spacing: 6) {
                        Button {
                            copyToPasteboard()
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: copy.copied ? "checkmark" : "doc.on.doc")
                                    .font(.system(size: 10, weight: .semibold))
                                    .symbolEffect(.bounce, value: copy.copied)
                                Text(copy.copied ? "Copied" : "Copy")
                                    .font(.pucho(11, .medium))
                            }
                            .foregroundStyle(Color.Muted)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Color.Chip)
                            .clipShape(Capsule())
                        }
                        .buttonStyle(SpringButtonStyle())
                        .help("Copy answer")

                        Button {
                            saveAsPDF()
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: copy.saved ? "checkmark" : "arrow.down.doc")
                                    .font(.system(size: 10, weight: .semibold))
                                    .symbolEffect(.bounce, value: copy.saved)
                                Text(copy.saved ? "Saved" : "PDF")
                                    .font(.pucho(11, .medium))
                            }
                            .foregroundStyle(Color.Muted)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Color.Chip)
                            .clipShape(Capsule())
                        }
                        .buttonStyle(SpringButtonStyle())
                        .help("Save answer as PDF")
                    }
                }
            }

            if !isUser { Spacer(minLength: 60) }
        }
        .frame(maxWidth: .infinity, alignment: isUser ? .trailing : .leading)
        .scaleEffect(pop.shown ? 1 : 0.86, anchor: isUser ? .bottomTrailing : .bottomLeading)
        .offset(y: pop.shown ? 0 : 14)
        .opacity(pop.shown ? 1 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                pop.shown = true
            }
        }
    }

    private func saveAsPDF() {
        let panel = NSSavePanel()
        panel.title = "Save answer as PDF"
        panel.allowedContentTypes = [.pdf]
        panel.canCreateDirectories = true
        panel.nameFieldStringValue = "Pucho.pdf"

        let finish: (NSApplication.ModalResponse) -> Void = { response in
            guard response == .OK, let url = panel.url else { return }
            let text = message.content
            DispatchQueue.global(qos: .userInitiated).async {
                let data = PDFHelper.makePDFData(text: text, title: "Pucho")
                DispatchQueue.main.async {
                    guard let data, (try? data.write(to: url)) != nil else { return }
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        copy.saved = true
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        withAnimation(.easeOut(duration: 0.2)) {
                            copy.saved = false
                        }
                    }
                }
            }
        }

        if let window = NSApp.windows.first(where: { $0.isVisible && !($0 is NSPanel) }) {
            panel.beginSheetModal(for: window, completionHandler: finish)
        } else {
            finish(panel.runModal())
        }
    }

    private func copyToPasteboard() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(message.content, forType: .string)
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            copy.copied = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation(.easeOut(duration: 0.2)) {
                copy.copied = false
            }
        }
    }

    private func attachmentView(_ att: Attachment) -> some View {
        Group {
            switch att.type {
            case .image:
                imageAttachment(att)
            case .pdf:
                pdfAttachment(att)
            }
        }
    }

    private func imageAttachment(_ att: Attachment) -> some View {
        Group {
            if let ns = NSImage(data: att.payload),
               let cg = ns.cgImage(forProposedRect: nil, context: nil, hints: nil) {
                Image(decorative: cg, scale: 1)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 200)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                Text("Image could not be shown")
                    .font(.pucho(12))
                    .foregroundStyle(Color.Muted)
            }
        }
    }

    private func pdfAttachment(_ att: Attachment) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "doc.fill")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(isUser ? Color(hex: "FBF8F2") : Color.Ink)
            VStack(alignment: .leading, spacing: 1) {
                Text(att.name)
                    .font(.pucho(13, .medium))
                    .foregroundStyle(isUser ? Color(hex: "FBF8F2") : Color.Ink)
                Text("PDF")
                    .font(.pucho(11))
                    .foregroundStyle(isUser ? Color(hex: "FBF8F2").opacity(0.7) : Color.Muted)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(isUser ? Color.white.opacity(0.14) : Color.Chip)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
