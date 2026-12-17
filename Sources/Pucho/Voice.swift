import AVFoundation
import Speech


enum VoiceError: LocalizedError {
    case micDenied
    case speechDenied
    case notAvailable
    case engineFailed(String)

    var errorDescription: String? {
        switch self {
        case .micDenied:
            return "Microphone access is off. Turn it on in System Settings > Privacy & Security > Microphone."
        case .speechDenied:
            return "Speech recognition is off. Turn it on in System Settings > Privacy & Security > Speech Recognition."
        case .notAvailable:
            return "Speech recognition is not available on this Mac."
        case .engineFailed(let message):
            return "Could not start the microphone: \(message)"
        }
    }
}

enum Voice {
    /// Asks for microphone and speech permissions.
    static func permissions() async throws {
        let speech = await withCheckedContinuation { (cont: CheckedContinuation<Bool, Never>) in
            SFSpeechRecognizer.requestAuthorization { status in
                cont.resume(returning: status == .authorized)
            }
        }
        guard speech else { throw VoiceError.speechDenied }
        let mic = await AVCaptureDevice.requestAccess(for: .audio)
        guard mic else { throw VoiceError.micDenied }
    }

    /// Asks for microphone and speech permissions, then starts listening.
    static func start(
        onPartial: @escaping (String) -> Void,
        onAutoFinish: @escaping (String) -> Void
    ) async throws {
        try await permissions()
        try VoiceRecorder.shared.start(onPartial: onPartial, onAutoFinish: onAutoFinish)
    }

    /// Stops listening and returns the text heard so far.
    @discardableResult
    static func stop() -> String {
        VoiceRecorder.shared.stop()
    }

    /// Stops listening and drops the text.
    static func cancel() {
        _ = VoiceRecorder.shared.stop()
    }
}

final class VoiceRecorder {
    static let shared = VoiceRecorder()

    private var engine: AVAudioEngine?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var latest = ""
    private var isRecording = false
    private var onPartial: ((String) -> Void)?
    private var onAutoFinish: ((String) -> Void)?
    private var silenceTimer: Timer?
    private var silenceCount = 0

    /// Start voice recording with automatic finish after a short silence.
    /// - Parameters:
    ///   - onPartial: Called with the latest transcribed text as the user speaks.
    ///   - onAutoFinish: Called when the user stops speaking (silence) or on error.
    ///   - locale: The locale to use for speech recognition (e.g., "bn" for Bengali).
    func start(
        onPartial: @escaping (String) -> Void,
        onAutoFinish: @escaping (String) -> Void,
        locale: String = ""
    ) throws {
        if isRecording { _ = stop() }
        latest = ""
        self.onPartial = onPartial
        self.onAutoFinish = onAutoFinish

        // Use the specified locale, or fall back to the system locale, or en-US.
        let targetLocale = locale.isEmpty ? Locale.current : Locale(identifier: locale)
        guard let rec = SFSpeechRecognizer(locale: targetLocale)
            ?? SFSpeechRecognizer(locale: Locale(identifier: "en-US")),
              rec.isAvailable else {
            throw VoiceError.notAvailable
        }

        let engine = AVAudioEngine()
        self.engine = engine
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)

        let req = SFSpeechAudioBufferRecognitionRequest()
        req.shouldReportPartialResults = true
        if rec.supportsOnDeviceRecognition { req.requiresOnDeviceRecognition = true }
        // Allow the recognizer to infer the language from the audio.
        // Request handles the audio; the recognizer uses the locale we passed.
        request = req

        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            req.append(buffer)
        }
        engine.prepare()
        do {
            try engine.start()
        } catch {
            input.removeTap(onBus: 0)
            self.engine = nil
            request = nil
            throw VoiceError.engineFailed(error.localizedDescription)
        }
        isRecording = true
        silenceCount = 0

        task = rec.recognitionTask(with: req) { [weak self] result, error in
            guard let self else { return }
            if let result {
                let text = result.bestTranscription.formattedString
                DispatchQueue.main.async {
                    guard self.isRecording else { return }
                    self.latest = text
                    self.onPartial?(text)
                    // Reset silence counter when we hear new speech.
                    if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        self.silenceCount = 0
                    }
                }
            }
            if error != nil {
                DispatchQueue.main.async {
                    guard self.isRecording else { return }
                    let text = self.latest.trimmingCharacters(in: .whitespacesAndNewlines)
                    self.finish()
                    self.onAutoFinish?(text)
                }
            }
        }

        // Start a timer to detect silence and auto-finish.
        silenceTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.checkSilence()
        }
    }

    private func checkSilence() {
        guard isRecording else { return }
        // If we have no new speech for 2-3 seconds, finish and send.
        if latest.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            silenceCount += 1
            // 0.5 second timer, so 6 ticks = 3 seconds, 4 ticks = 2 seconds
            if silenceCount >= 6 {
                finish()
                onAutoFinish?("")
            }
        } else {
            silenceCount = 0
        }
    }

    /// Stop recording and return the transcribed text.
    @discardableResult
    func stop() -> String {
        let text = latest.trimmingCharacters(in: .whitespacesAndNewlines)
        finish()
        return text
    }

    private func finish() {
        isRecording = false
        request?.endAudio()
        task?.cancel()
        silenceTimer?.invalidate()
        silenceTimer = nil
        if let engine {
            if engine.isRunning { engine.stop() }
            engine.inputNode.removeTap(onBus: 0)
        }
        engine = nil
        request = nil
        task = nil
        onPartial = nil
        onAutoFinish = nil
    }
}

