import Foundation
import SwiftUI

final class ModelSettings: ObservableObject, Observable {
    static let shared = ModelSettings()

    @ObservationIgnored
    private let defaults: UserDefaults

    @Published var model: String {
        didSet { defaults.set(model, forKey: "model") }
    }

    @Published var ollamaURLString: String {
        didSet {
            if let url = URL(string: ollamaURLString) {
                ollamaURLString = url.absoluteString
            } else {
                ollamaURLString = URL(string: "http://127.0.0.1:11434")!.absoluteString
            }
        }
    }

    var ollamaURL: URL {
        URL(string: ollamaURLString) ?? URL(string: "http://127.0.0.1:11434")!
    }

    init() {
        self.defaults = UserDefaults.standard
        let model = defaults.object(forKey: "model") as? String ?? "qwen2.5vl:7b"
        let urlString = defaults.object(forKey: "ollamaURL") as? String ?? "http://127.0.0.1:11434"
        self.model = model
        self.ollamaURLString = urlString
        _ = ollamaURL
    }
}
