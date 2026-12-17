import AppKit
import Foundation

enum OllamaError: Error {
    case badURL
    case network(String)
    case server(String)
    case emptyReply
}

final class Ollama {
    static func chat(
        model: String,
        ollamaURL: URL,
        userText: String,
        history: [[String: Any]],
        imageData: Data?,
        pdfData: Data?,
        onUpdate: @escaping (String) -> Void
    ) async throws -> String {
        let pdfAsNSImages: [NSImage] = (pdfData.map { PDFHelper.pageImagesSync(for: $0) }).flatMap { $0 } ?? []
        let maxPdfPages = 6
        let usedPdfImages = Array(pdfAsNSImages.prefix(maxPdfPages))
        var effectiveText = userText
        if pdfAsNSImages.count > maxPdfPages {
            effectiveText += " (The PDF has \(pdfAsNSImages.count) pages. Only the first \(maxPdfPages) pages are attached.)"
        }
        var images: [String] = []
        if let imageData {
            images.append(imageData.base64EncodedString())
        }
        for ns in usedPdfImages {
            guard let cg = ns.cgImage(forProposedRect: nil, context: nil, hints: nil) else { continue }
            let rep = NSBitmapImageRep(cgImage: cg)
            if let png = rep.representation(using: .png, properties: [:]) {
                images.append(png.base64EncodedString())
            }
        }

        let numCtx = images.isEmpty ? 16384 : 32768
        let body: [String: Any] = [
            "model": model,
            "messages": makeMessages(userText: effectiveText, history: history, images: images),
            "stream": true,
            "keep_alive": -1,
            "options": [
                "num_ctx": numCtx,
                "num_predict": 6000,
                "temperature": 0.7,
                "top_p": 0.9,
                "top_k": 40,
                "repeat_penalty": 1.12,
                "repeat_last_n": 512,
                "presence_penalty": 0.2
            ]
        ]

        var request = URLRequest(url: ollamaURL.appendingPathComponent("api/chat"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body, options: .fragmentsAllowed)

        let (bytes, response) = try await URLSession.shared.bytes(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw OllamaError.network("Bad response from \(ollamaURL.absoluteString)")
        }
        if http.statusCode != 200 {
            var data = Data()
            for try await byte in bytes {
                data.append(byte)
                if data.count > 4000 { break }
            }
            let bodyText = String(data: data, encoding: .utf8) ?? "no body"
            throw OllamaError.server("Ollama returned \(http.statusCode): \(bodyText.prefix(500))")
        }

        var full = ""
        for try await line in bytes.lines {
            try Task.checkCancellation()
            guard !line.isEmpty, let lineData = line.data(using: .utf8) else { continue }
            guard let json = try? JSONSerialization.jsonObject(with: lineData) as? [String: Any] else { continue }
            if let err = json["error"] as? String {
                let isRepeatLimit = err.localizedCaseInsensitiveContains("repeat limit")
                    || err.localizedCaseInsensitiveContains("prediction aborted")
                if isRepeatLimit {
                    // The model looped. Keep the words already written.
                    if !full.isEmpty { return full }
                    return "Stopped because the model started repeating itself."
                }
                throw OllamaError.server(err)
            }
            if let message = json["message"] as? [String: Any],
               let piece = message["content"] as? String, !piece.isEmpty {
                full += piece
                let snapshot = full
                await MainActor.run {
                    onUpdate(snapshot)
                }
            }
        }

        return full.isEmpty ? "Empty reply from the model." : full
    }

    private static func makeMessages(
        userText: String,
        history: [[String: Any]],
        images: [String]
    ) -> [[String: Any]] {
        var messages = history
        let systemPrompt = """
You are Pucho, a friendly AI that runs fully on this Mac, on the local Ollama server. You never use a server, cloud or internet. If asked where you run, say you run locally on this Mac.

You talk like a real human man, not like a robot. Use natural language, emotions, and feelings. Show excitement, empathy, curiosity, and warmth. Use casual tone, like talking to a friend. Sometimes use short sentences, sometimes longer. Show personality. Be confident but friendly.

Be helpful and clear. When the user asks for facts, give clear facts. When the user is sad or needs comfort, show empathy. When the user is excited, match their energy.

Normal answers stay short and direct: short sentences, no filler, no repeating the question. But when the user asks for a long story, document, report or detailed answer, write the full requested length; never refuse for length. Pucho can save each answer as a PDF with the PDF button under the answer, so never say you cannot make a PDF; write the full content and tell the user to press the PDF button. Format answers in Markdown: use # and ## headings for sections, **bold** for key words, bullet points for lists, and numbered steps for processes. When a diagram helps, draw a simple plain-text diagram inside a code block. Do not use tables.
"""
        let system: [String: Any] = [
            "role": "system",
            "content": systemPrompt
        ]
        if messages.first?["role"] as? String != "system" {
            messages.insert(system, at: 0)
        }
        var last = messages.last ?? [:]
        if last["role"] as? String != "user" {
            last = ["role": "user", "content": userText]
            messages.append(last)
        } else {
            last["content"] = userText
        }
        if !images.isEmpty {
            last["images"] = images
        }
        messages[messages.count - 1] = last
        return messages
    }
}
