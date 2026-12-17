import Combine
import Foundation

enum OllamaStatus {
    case starting
    case on
    case off
}

/// Starts a local Ollama server when Pucho opens and stops it when Pucho quits.
final class OllamaProcess: ObservableObject {
    static let shared = OllamaProcess()

    @Published var status: OllamaStatus = .off

    private let queue = DispatchQueue(label: "ai.pucho.ollama")
    private var process: Process?
    private var logHandle: FileHandle?
    private let brewLabel = "sh.brew.ollama"
    private let pingURL = URL(string: "http://127.0.0.1:11434/api/tags")!
    private let portURL = URL(string: "http://127.0.0.1:11434")!
    private var monitor: Timer?
    private var startedAt: Date?

    private init() {}

    // MARK: Public

    func start() {
        startedAt = Date()
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.status = .starting
            self.monitor?.invalidate()
            self.monitor = Timer.scheduledTimer(withTimeInterval: 1.2, repeats: true) { [weak self] _ in
                self?.refreshStatus()
            }
        }
        queue.async { [weak self] in
            guard let self else { return }
            // Keep the Homebrew background service from restarting Ollama after Pucho quits.
            let uid = getuid()
            self.runLaunchctl(["disable", "gui/\(uid)/\(self.brewLabel)"])
            self.runLaunchctl(["bootout", "gui/\(uid)/\(self.brewLabel)"])

            // Wait briefly for the old server to release the port.
            for _ in 0..<10 {
                if !self.isServerUp() { break }
                usleep(150_000)
            }

            if self.isServerUp() {
                self.running = true
                return
            }
            self.spawnServer()
        }
    }

    func stop() {
        DispatchQueue.main.async { [weak self] in
            self?.monitor?.invalidate()
            self?.monitor = nil
            self?.status = .off
        }
        queue.sync {
            if let p = self.process, p.isRunning {
                p.terminate()
            }
            self.process = nil
        }

        // Give the server a moment to exit.
        usleep(500_000)

        // Stop any remaining Ollama server or model runner owned by this user.
        killMatching("ollama serve")
        killMatching("ollama runner")

        let uid = getuid()
        runLaunchctl(["bootout", "gui/\(uid)/\(brewLabel)"])
        running = false
    }

    private func refreshStatus() {
        var request = URLRequest(url: pingURL)
        request.timeoutInterval = 1
        URLSession.shared.dataTask(with: request) { [weak self] _, response, _ in
            guard let self else { return }
            let up = (response as? HTTPURLResponse)?.statusCode == 200
            DispatchQueue.main.async {
                if up {
                    if self.status != .on { self.status = .on }
                } else if self.status == .starting {
                    if let startedAt = self.startedAt, Date().timeIntervalSince(startedAt) > 20 {
                        self.status = .off
                    }
                } else if self.status != .off {
                    self.status = .off
                }
            }
        }.resume()
    }

    /// Waits until the local Ollama server answers so the first chat works.
    func waitUntilReady(timeout: TimeInterval = 25) async {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            var request = URLRequest(url: pingURL)
            request.timeoutInterval = 1
            if let (_, response) = try? await URLSession.shared.data(for: request),
               let http = response as? HTTPURLResponse, http.statusCode == 200 {
                return
            }
            try? await Task.sleep(nanoseconds: 300_000_000)
        }
    }

    // MARK: Private

    private var running = false

    private func isServerUp() -> Bool {
        var request = URLRequest(url: portURL)
        request.timeoutInterval = 1
        let semaphore = DispatchSemaphore(value: 0)
        var up = false
        let task = URLSession.shared.dataTask(with: request) { _, response, _ in
            if let http = response as? HTTPURLResponse, http.statusCode < 500 {
                up = true
            }
            semaphore.signal()
        }
        task.resume()
        _ = semaphore.wait(timeout: .now() + 2)
        return up
    }

    private func findBinary() -> String? {
        let candidates = [
            "/opt/homebrew/bin/ollama",
            "/usr/local/bin/ollama",
            "/Applications/Ollama.app/Contents/Resources/ollama"
        ]
        for path in candidates where FileManager.default.isExecutableFile(atPath: path) {
            return path
        }
        // Fall back to searching PATH.
        let env = ProcessInfo.processInfo.environment
        if let path = env["PATH"] {
            for dir in path.split(separator: ":") {
                let full = "\(dir)/ollama"
                if FileManager.default.isExecutableFile(atPath: full) { return full }
            }
        }
        return nil
    }

    private func spawnServer() {
        guard let binary = findBinary() else {
            NSLog("Pucho: ollama binary was not found.")
            return
        }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: binary)
        p.arguments = ["serve"]

        var env = ProcessInfo.processInfo.environment
        env["OLLAMA_HOST"] = "127.0.0.1:11434"
        env["OLLAMA_KEEP_ALIVE"] = "-1"
        p.environment = env

        let logPath = NSTemporaryDirectory() + "pucho-ollama.log"
        FileManager.default.createFile(atPath: logPath, contents: nil)
        if let handle = FileHandle(forWritingAtPath: logPath) {
            p.standardOutput = handle
            p.standardError = handle
            self.logHandle = handle
        }

        do {
            try p.run()
            self.process = p
            self.running = true
        } catch {
            NSLog("Pucho: could not start Ollama: \(error.localizedDescription)")
        }
    }

    private func runLaunchctl(_ args: [String]) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        p.arguments = args
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        try? p.run()
        p.waitUntilExit()
    }

    private func killMatching(_ pattern: String) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/pkill")
        p.arguments = ["-f", pattern]
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        try? p.run()
        p.waitUntilExit()
    }
}
