import Foundation
import SwiftUI
import Observation

@Observable
final class ChatStore {
    static let shared = ChatStore()

    var currentChat: Chat?
    var chats: [Chat] = []

    private let historyURL: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let dir = base.appendingPathComponent("Pucho", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("history.json")
    }()

    init() {
        load()
        newChat()
    }

    func newChat() {
        save()
        currentChat = Chat(
            id: UUID().uuidString,
            createdAt: Date(),
            messages: []
        )
    }

    func openChat(_ id: String) {
        save()
        guard let chat = chats.first(where: { $0.id == id }) else { return }
        currentChat = chat
    }

    func addUserMessage(_ text: String, attachments: [Attachment]) {
        guard var chat = currentChat else { return }
        let id = UUID().uuidString
        chat.messages.append(Message(id: id, role: .user, content: text, attachments: attachments))
        currentChat = chat
        save()
    }

    func addAssistantMessage(_ content: String, attachments: [Attachment] = []) {
        guard var chat = currentChat else { return }
        let id = UUID().uuidString
        chat.messages.append(Message(id: id, role: .assistant, content: content, attachments: attachments))
        currentChat = chat
    }

    func appendAssistantChunk(_ text: String) {
        guard var chat = currentChat,
              let last = chat.messages.last,
              last.role == .assistant else { return }
        var m = last
        m.content += text
        chat.messages[chat.messages.count - 1] = m
        currentChat = chat
    }

    /// Merges the current chat into the history list and writes it to disk.
    func save() {
        guard let current = currentChat else { return }
        // History keeps the text only, not the picture or PDF bytes.
        var chat = current
        chat.messages = chat.messages.map { msg in
            var m = msg
            m.attachments = []
            return m
        }
        if chat.messages.isEmpty {
            chats.removeAll { $0.id == chat.id }
        } else if let idx = chats.firstIndex(where: { $0.id == chat.id }) {
            chats[idx] = chat
        } else {
            chats.insert(chat, at: 0)
        }
        chats.sort { $0.createdAt > $1.createdAt }
        persist()
    }

    func deleteChat(_ id: String) {
        chats.removeAll { $0.id == id }
        if currentChat?.id == id {
            currentChat = Chat(id: UUID().uuidString, createdAt: Date(), messages: [])
        }
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(chats) {
            try? data.write(to: historyURL, options: .atomic)
        }
    }

    private func load() {
        guard let data = try? Data(contentsOf: historyURL),
              let decoded = try? JSONDecoder().decode([Chat].self, from: data) else { return }
        chats = decoded.sorted { $0.createdAt > $1.createdAt }
    }
}

struct Chat: Identifiable, Codable {
    let id: String
    let createdAt: Date
    var messages: [Message]

    var title: String {
        guard let first = messages.first(where: { $0.role == .user })?.content else { return "New chat" }
        let line = first.split(whereSeparator: \.isNewline).first.map(String.init) ?? first
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return "New chat" }
        return trimmed.count > 28 ? String(trimmed.prefix(28)) + "…" : trimmed
    }
}

struct Message: Identifiable, Codable {
    let id: String
    let role: Role
    var content: String
    var attachments: [Attachment]
}

enum Role: String, Codable {
    case user
    case assistant
}

struct Attachment: Identifiable, Codable {
    let id: String
    let type: AttachmentType
    let name: String
    let payload: Data
}

enum AttachmentType: String, Codable {
    case image
    case pdf
}
