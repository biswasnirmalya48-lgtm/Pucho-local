import Foundation

enum CommandCollection {
    static var commands: [any Command] { [] }
}

protocol Command {
    var name: String { get }
}

enum PuchoCommands: Command {
    case newChat
    case savePdfPagesAsImages

    init() {
        self = .newChat
    }

    var name: String {
        switch self {
        case .newChat: return "New chat"
        case .savePdfPagesAsImages: return "Save PDF pages as images"
        }
    }
}
