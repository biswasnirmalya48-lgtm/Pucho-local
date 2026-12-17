import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var settings = ModelSettings.shared
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Settings")
                .font(.pucho(18, .bold))
                .foregroundStyle(Color.Ink)

            field(title: "Model", placeholder: "qwen2.5vl:7b", text: Binding(get: { settings.model }, set: { settings.model = $0 }))
            field(title: "Ollama URL", placeholder: "http://127.0.0.1:11434", text: Binding(get: { settings.ollamaURLString }, set: { settings.ollamaURLString = $0 }))

            Text("Pucho talks only to Ollama on this Mac. It does not use any cloud service.")
                .font(.pucho(12))
                .foregroundStyle(Color.Muted)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)

            HStack {
                Spacer()
                Button("Done") { dismiss() }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.plain)
                    .font(.pucho(14, .semibold))
                    .foregroundStyle(Color(hex: "FBF8F2"))
                    .padding(.horizontal, 22)
                    .padding(.vertical, 9)
                    .background(Color.Accent)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .padding(24)
        .frame(width: 440, height: 360)
        .background(Color.Background)

    }

    private func field(title: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.pucho(12, .medium))
                .foregroundStyle(Color.Muted)
            TextField(placeholder, text: text)
                .textFieldStyle(.plain)
                .font(.pucho(13.5))
                .foregroundStyle(Color.Ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(Color.Surface)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.Hairline, lineWidth: 1)
                )
        }
    }
}
