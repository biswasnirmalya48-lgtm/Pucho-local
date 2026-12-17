import AppKit
import UniformTypeIdentifiers

/// Opens a native macOS file panel directly on the main window without a SwiftUI sheet.
@MainActor
enum FilePicker {
    static func pickImage(completion: @escaping (Data?) -> Void) {
        pick(allowed: [.image], maxBytes: 10 * 1024 * 1024, title: "Choose a picture", completion: completion)
    }

    static func pickPDF(completion: @escaping (Data?) -> Void) {
        pick(allowed: [.pdf], maxBytes: 50 * 1024 * 1024, title: "Choose a PDF", completion: completion)
    }

    private static func pick(
        allowed: [UTType],
        maxBytes: Int,
        title: String,
        completion: @escaping (Data?) -> Void
    ) {
        let panel = NSOpenPanel()
        panel.title = title
        panel.allowedContentTypes = allowed
        panel.allowsMultipleSelection = false
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.canCreateDirectories = false

        let handler: (NSApplication.ModalResponse) -> Void = { response in
            guard response == .OK, let url = panel.url else {
                DispatchQueue.main.async { completion(nil) }
                return
            }
            DispatchQueue.global(qos: .userInitiated).async {
                let data = try? Data(contentsOf: url)
                DispatchQueue.main.async {
                    if let data, data.count < maxBytes {
                        completion(data)
                    } else {
                        completion(nil)
                    }
                }
            }
        }

        let host = NSApp.windows.first { $0.isVisible && !($0 is NSPanel) } ?? NSApp.mainWindow
        if let host {
            panel.beginSheetModal(for: host, completionHandler: handler)
        } else {
            handler(panel.runModal())
        }
    }
}
