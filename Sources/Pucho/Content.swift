import SwiftUI

final class UIState: ObservableObject {
    @Published var showSettings: Bool = false
    @Published var showHistory: Bool = true
    @Published var input: String = ""
    @Published var recording: Bool = false
    @Published var transcribed: String = ""
    @Published var selectedImageData: Data? = nil
    @Published var selectedPdfData: Data? = nil
    @Published var isSending: Bool = false
    var chatTask: Task<Void, Never>? = nil
}

private func markStoppedIfEmpty(index: Int) {
    let current = ChatStore.shared.currentChat?.messages[index - 1].content ?? ""
    if current.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
        ChatStore.shared.currentChat?.messages[index - 1].content = "Stopped."
    }
    ChatStore.shared.save()
}

func runChat(userText: String, imageData: Data?, pdfData: Data?) async {
    await MainActor.run {
        ChatStore.shared.addAssistantMessage("")
        UIStateHolder.shared?.isSending = true
    }
    guard let index = ChatStore.shared.currentChat?.messages.count, index > 0 else { return }

    let model = ModelSettings.shared.model
    let url = ModelSettings.shared.ollamaURL

    await OllamaProcess.shared.waitUntilReady()

    do {
        let reply = try await Ollama.chat(
            model: model,
            ollamaURL: url,
            userText: userText,
            history: chatHistory(excludingLast: true),
            imageData: imageData,
            pdfData: pdfData,
            onUpdate: { partial in
                if Task.isCancelled { return }
                ChatStore.shared.currentChat?.messages[index - 1].content = partial
            }
        )
        if Task.isCancelled {
            markStoppedIfEmpty(index: index)
        } else {
            ChatStore.shared.currentChat?.messages[index - 1].content = reply
            ChatStore.shared.save()
        }
    } catch is CancellationError {
        markStoppedIfEmpty(index: index)
    } catch let urlError as URLError where urlError.code == .cancelled {
        markStoppedIfEmpty(index: index)
    } catch let error as OllamaError {
        let text: String
        switch error {
        case .badURL:
            text = "The Ollama URL is not valid. Check it in Settings."
        case .network(let message):
            text = "Could not reach Ollama on \(url.host ?? "localhost"):\(url.port ?? 11434). \(message)"
        case .server(let message):
            text = "Ollama answered with an error: \(message)"
        case .emptyReply:
            text = "Ollama sent an empty reply."
        }
        ChatStore.shared.currentChat?.messages[index - 1].content = text
        ChatStore.shared.save()
    } catch {
        ChatStore.shared.currentChat?.messages[index - 1].content =
            "Could not reach Ollama. Make sure Ollama is running on \(url.host ?? "localhost"):\(url.port ?? 11434)."
        ChatStore.shared.save()
    }
    await MainActor.run {
        UIStateHolder.shared?.isSending = false
        UIStateHolder.shared?.chatTask = nil
    }
}

enum UIStateHolder {
    static weak var shared: UIState?
}

func chatHistory(excludingLast: Bool = false) -> [[String: Any]] {
    guard let chat = ChatStore.shared.currentChat else { return [] }
    var msgs = chat.messages
    if excludingLast, let last = msgs.last, last.role == .assistant {
        msgs.removeLast()
    }
    return msgs
        .filter { !$0.content.isEmpty }
        .map { msg in
            [
                "role": msg.role == .user ? "user" : "assistant",
                "content": msg.content
            ]
        }
}
