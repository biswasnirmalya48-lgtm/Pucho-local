import SwiftUI

struct ChatInputView: View {
    @ObservedObject var ui: UIState
    var store: ChatStore
    @StateObject private var pop = PopState()

    private var canSend: Bool {
        if ui.isSending { return false }
        if !ui.input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return true }
        return ui.selectedImageData != nil || ui.selectedPdfData != nil
    }

    var body: some View {
        VStack(spacing: 8) {
            if ui.recording {
                statusRow(icon: "waveform", tint: Color.Accent, text: ui.transcribed.isEmpty ? "Listening…" : ui.transcribed)
                    .transition(.opacity)
            } else if !ui.transcribed.isEmpty {
                statusRow(icon: "checkmark.circle.fill", tint: Color(hex: "4B7A52"), text: ui.transcribed)
                    .transition(.opacity)
            }

            if ui.selectedImageData != nil || ui.selectedPdfData != nil {
                HStack(spacing: 8) {
                    if ui.selectedImageData != nil { chip("photo.fill", "Picture") { ui.selectedImageData = nil } }
                    if ui.selectedPdfData != nil { chip("doc.fill", "PDF") { ui.selectedPdfData = nil } }
                    Spacer()
                }
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            HStack(alignment: .bottom, spacing: 6) {
                Button {
                    FilePicker.pickImage { data in
                        guard let data else { return }
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { ui.selectedImageData = data }
                    }
                } label: {
                    Image(systemName: ui.selectedImageData != nil ? "checkmark.circle.fill" : "photo")
                        .font(.system(size: 15))
                        .foregroundStyle(ui.selectedImageData != nil ? Color(hex: "4B7A52") : Color.Muted)
                        .frame(width: 32, height: 36)
                        .symbolEffect(.bounce, value: ui.selectedImageData != nil)
                }
                .buttonStyle(SpringButtonStyle())
                .help("Add picture")

                Button {
                    FilePicker.pickPDF { data in
                        guard let data else { return }
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { ui.selectedPdfData = data }
                    }
                } label: {
                    Image(systemName: ui.selectedPdfData != nil ? "checkmark.circle.fill" : "doc")
                        .font(.system(size: 15))
                        .foregroundStyle(ui.selectedPdfData != nil ? Color(hex: "4B7A52") : Color.Muted)
                        .frame(width: 32, height: 36)
                        .symbolEffect(.bounce, value: ui.selectedPdfData != nil)
                }
                .buttonStyle(SpringButtonStyle())
                .help("Add PDF")

                Button {
                    Task { await toggleMic() }
                } label: {
                    Image(systemName: ui.recording ? "mic.fill" : "mic")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(ui.recording ? Color.red : Color.Muted)
                        .frame(width: 32, height: 36)
                        .symbolEffect(.pulse, options: .repeating, isActive: ui.recording)
                }
                .buttonStyle(SpringButtonStyle())
                .help(ui.recording ? "Voice recording: on" : "Tap to record voice")

                TextField("Type a message…", text: $ui.input, axis: .vertical)
                    .lineLimit(1...5)
                    .textFieldStyle(.plain)
                    .font(.pucho(14.5))
                    .foregroundStyle(Color.Ink)
                    .padding(.vertical, 8)
                    .onKeyPress(phases: .down) { press in
                        guard press.key == .return else { return .ignored }
                        if press.modifiers.contains(.shift) { return .ignored }
                        if canSend { send() }
                        return .handled
                    }

                Button {
                    if ui.isSending {
                        stop()
                    } else {
                        send()
                    }
                } label: {
                    Image(systemName: ui.isSending ? "stop.fill" : "arrow.up")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background((canSend || ui.isSending) ? (ui.isSending ? Color(hex: "B9534A") : Color.Accent) : Color(hex: "B9B1A3"))
                        .clipShape(Circle())
                        .shadow(color: (canSend || ui.isSending) ? .black.opacity(0.22) : .clear, radius: 6, y: 3)
                        .symbolEffect(.bounce, value: ui.isSending)
                }
                .buttonStyle(SpringButtonStyle())
                .disabled(!canSend && !ui.isSending)
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: canSend)
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: ui.isSending)
                .help(ui.isSending ? "Stop" : "Send")
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Color.Surface)
            .clipShape(RoundedRectangle(cornerRadius: 23, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 23, style: .continuous)
                    .stroke(ui.recording ? Color.red.opacity(0.5) : Color.Hairline, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.07), radius: 10, y: 4)
        }
        .padding(.horizontal, 20)
        .padding(.top, 6)
        .padding(.bottom, 6)
        .frame(maxWidth: 760)
        .frame(maxWidth: .infinity)
        .scaleEffect(pop.shown ? 1 : 0.96)
        .opacity(pop.shown ? 1 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.75).delay(0.1)) {
                pop.shown = true
            }
        }
    }

    private func statusRow(icon: String, tint: Color, text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11))
                .foregroundStyle(tint)
                .symbolEffect(.pulse, options: .repeating, value: text)
            Text(text)
                .font(.pucho(12, .medium))
                .foregroundStyle(Color.Muted)
                .lineLimit(1)
            Spacer()
        }
        .padding(.horizontal, 6)
    }

    private func chip(_ icon: String, _ title: String, onRemove: @escaping () -> Void) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 11))
            Text(title)
                .font(.pucho(12, .medium))
            Button(action: onRemove) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
            }
            .buttonStyle(SpringButtonStyle())
        }
        .foregroundStyle(Color.Ink)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Color.Chip)
        .clipShape(Capsule())
    }

    @MainActor
    private func send() {
        if ui.recording {
            Voice.cancel()
            ui.recording = false
        }

        let text = ui.input.trimmingCharacters(in: .whitespacesAndNewlines)
        let image = ui.selectedImageData
        let pdf = ui.selectedPdfData
        guard !text.isEmpty || image != nil || pdf != nil else { return }

        var attachments: [Attachment] = []
        if let image {
            attachments.append(Attachment(id: UUID().uuidString, type: .image, name: "image", payload: image))
        }
        if let pdf {
            attachments.append(Attachment(id: UUID().uuidString, type: .pdf, name: "document.pdf", payload: pdf))
        }

        let shownText = text.isEmpty ? (image != nil ? "Sent a picture" : "Sent a PDF") : text
        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
            store.addUserMessage(shownText, attachments: attachments)
            ui.input = ""
            ui.transcribed = ""
            ui.selectedImageData = nil
            ui.selectedPdfData = nil
        }
        let prompt = text.isEmpty ? "Describe the attached content." : text

        ui.chatTask = Task {
            await runChat(userText: prompt, imageData: image, pdfData: pdf)
        }
    }

    @MainActor
    private func stop() {
        ui.chatTask?.cancel()
        ui.chatTask = nil
    }

    @MainActor
    private func toggleMic() async {
        if ui.recording {
            // Stop recording and send what was heard.
            Voice.cancel()
            ui.recording = false
            if !ui.transcribed.isEmpty {
                send()
            }
            return
        }
        guard !ui.isSending else { return }
        do {
            try await Voice.permissions()
        } catch {
            ui.transcribed = error.localizedDescription
            return
        }
        ui.recording = true
        ui.transcribed = ""
        ui.input = ""
        do {
            try VoiceRecorder.shared.start(
                onPartial: { text in
                    Task { @MainActor in
                        ui.transcribed = text
                        ui.input = text
                    }
                },
                onAutoFinish: { text in
                    Task { @MainActor in
                        ui.recording = false
                        if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            ui.transcribed = "Heard: \(text)"
                            send()
                        } else {
                            ui.transcribed = ""
                        }
                    }
                },
                locale: "bn"  // Bengali locale for Indian Bengali support
            )
        } catch {
            ui.recording = false
            ui.transcribed = error.localizedDescription
        }
    }

}
