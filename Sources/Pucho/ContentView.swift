import SwiftUI

final class SplashState: ObservableObject {
    @Published var visible: Bool = true
}

struct ContentView: View {
    var store: ChatStore
    @StateObject private var ui = UIState()
    @StateObject private var splash = SplashState()

    private var messages: [Message] { store.currentChat?.messages ?? [] }

    var body: some View {
        ZStack {
            AnimatedBackground()

            HStack(spacing: 0) {
                if ui.showHistory {
                    historyBar
                        .transition(.move(edge: .leading).combined(with: .opacity))
                }

                VStack(spacing: 0) {
                    OllamaStatusBar()

                    topBar

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        if messages.isEmpty {
                            emptyState
                        } else {
                            ForEach(Array(messages.enumerated()), id: \.element.id) { index, msg in
                                if msg.role == .assistant && msg.content.isEmpty && index == messages.count - 1 {
                                    TypingBubble()
                                } else {
                                    MessageView(message: msg)
                                        .id(msg.id)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 20)
                    .frame(maxWidth: 760, alignment: .leading)
                    .frame(maxWidth: .infinity)
                }
                .defaultScrollAnchor(.bottom)

                    inputBar

                    MadeByLine(fontSize: 9.5)
                        .padding(.top, 8)
                        .padding(.bottom, 10)
                }
            }

            if splash.visible {
                splashView
                    .transition(.opacity.combined(with: .scale(scale: 1.06)))
                    .zIndex(10)
            }
        }
        .background(Color.Background)
        .sheet(isPresented: $ui.showSettings) {
            SettingsView()
        }
        .frame(minWidth: 720, minHeight: 540)
        .background(WindowAccessor())
        .onAppear {
            UIStateHolder.shared = ui
        }
        .task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            withAnimation(.spring(response: 0.55, dampingFraction: 0.85)) {
                splash.visible = false
            }
        }
    }

    private var historyBar: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.Muted)
                Text("History")
                    .font(.pucho(13, .bold))
                    .foregroundStyle(Color.Ink)
                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.top, 16)
            .padding(.bottom, 10)

            if store.chats.isEmpty {
                Text("No chats yet")
                    .font(.pucho(11.5))
                    .foregroundStyle(Color.Muted)
                    .padding(.horizontal, 14)
                Spacer()
            } else {
                ScrollView {
                    VStack(spacing: 4) {
                        ForEach(store.chats) { chat in
                            HStack(spacing: 4) {
                                Button {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                        store.openChat(chat.id)
                                    }
                                } label: {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(chat.title)
                                            .font(.pucho(12.5, chat.id == store.currentChat?.id ? .semibold : .regular))
                                            .foregroundStyle(Color.Ink)
                                            .lineLimit(1)
                                        Text(chat.createdAt, formatter: Self.shortDate)
                                            .font(.pucho(9.5))
                                            .foregroundStyle(Color.Muted)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, 8)
                                    .padding(.leading, 10)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(SpringButtonStyle())

                                Button {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                        store.deleteChat(chat.id)
                                    }
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(Color.Muted)
                                        .frame(width: 24, height: 24)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(SpringButtonStyle())
                                .help("Delete chat")
                            }
                            .padding(.trailing, 6)
                            .background(chat.id == store.currentChat?.id ? Color.Chip : Color.clear)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.bottom, 10)
                }
            }
        }
        .frame(width: 200)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color.Surface.opacity(0.8))
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(Color.Hairline)
                .frame(width: 1)
        }
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            Button {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.78)) {
                    ui.showHistory.toggle()
                }
            } label: {
                Image(systemName: "sidebar.left")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.Ink)
                    .frame(width: 38, height: 38)
                    .background(Color.Surface)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.Hairline, lineWidth: 1))
                    .shadow(color: .black.opacity(0.05), radius: 4, y: 2)
            }
            .buttonStyle(SpringButtonStyle())
            .help(ui.showHistory ? "Hide history" : "Show history")

            Button {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                    store.newChat()
                }
            } label: {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.Ink)
                    .frame(width: 38, height: 38)
                    .background(Color.Surface)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.Hairline, lineWidth: 1))
                    .shadow(color: .black.opacity(0.05), radius: 4, y: 2)
            }
            .buttonStyle(SpringButtonStyle())
            .help("New chat")

            Spacer()

            HStack(spacing: 8) {
                RobotView(size: 30)
                VStack(alignment: .leading, spacing: -1) {
                    Text("Pucho")
                        .font(.pucho(18, .bold))
                        .foregroundStyle(Color.Ink)
                    Text("Chat · Ask · Explore")
                        .font(.pucho(9.5, .medium))
                        .foregroundStyle(Color.Muted)
                }
            }

            Spacer()

            Button {
                ui.showSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.Ink)
                    .frame(width: 38, height: 38)
                    .background(Color.Surface)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.Hairline, lineWidth: 1))
                    .shadow(color: .black.opacity(0.05), radius: 4, y: 2)
            }
            .buttonStyle(SpringButtonStyle())
            .help("Settings")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
    }

    private var inputBar: some View {
        ChatInputView(ui: ui, store: store)
    }

    private static let shortDate: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .short
        f.timeStyle = .none
        return f
    }()

    private var emptyState: some View {
        VStack(spacing: 12) {
            PopIn(delay: 0.05) {
                RobotView(size: 132)
                    .padding(.bottom, 2)
            }

            PopIn(delay: 0.15) {
                Text("Your AI Chat Buddy")
                    .font(.pucho(30, .bold))
                    .foregroundStyle(Color.Ink)
            }

            PopIn(delay: 0.25) {
                Text("Always here, always helpful. Ask anything, or attach a picture or PDF.")
                    .font(.pucho(13))
                    .foregroundStyle(Color.Muted)
                    .multilineTextAlignment(.center)
            }

            HStack(spacing: 8) {
                SuggestionChip(icon: "lightbulb", text: "Explain this topic", delay: 0.15) {
                    ui.input = "Explain this topic: "
                }
                SuggestionChip(icon: "chevron.left.forwardslash.chevron.right", text: "Write a code", delay: 0.25) {
                    ui.input = "Write a short code example for "
                }
                SuggestionChip(icon: "sparkles", text: "Give me ideas", delay: 0.35) {
                    ui.input = "Give me five creative ideas for "
                }
                SuggestionChip(icon: "bubble.left", text: "Just chat", delay: 0.45) {
                    ui.input = "Hi Pucho!"
                }
            }
            .padding(.top, 6)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 60)
    }

    private var splashView: some View {
        ZStack {
            Color.Background.ignoresSafeArea()

            TimelineView(.animation) { context in
                let t = context.date.timeIntervalSinceReferenceDate
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.6))
                        .frame(width: 460, height: 460)
                        .blur(radius: 70)
                        .offset(x: sin(t * 0.4) * 30)
                }
            }
            .ignoresSafeArea()

            VStack(spacing: 14) {
                PopIn(delay: 0.05) {
                    RobotView(size: 150)
                        .padding(.bottom, 6)
                }

                PopIn(delay: 0.18) {
                    Text("Pucho")
                        .font(.pucho(44, .bold))
                        .foregroundStyle(Color.Ink)
                }

                PopIn(delay: 0.30) {
                    HStack(spacing: 12) {
                        Rectangle()
                            .fill(Color.Hairline)
                            .frame(width: 34, height: 1.5)
                        Text("Chat · Ask · Explore")
                            .font(.pucho(13, .medium))
                            .foregroundStyle(Color.Muted)
                        Rectangle()
                            .fill(Color.Hairline)
                            .frame(width: 34, height: 1.5)
                    }
                    .padding(.bottom, 22)
                }

            }
        }
    }
}

struct OllamaStatusBar: View {
    @ObservedObject private var ollama = OllamaProcess.shared

    private var label: String {
        switch ollama.status {
        case .starting: return "Starting Ollama…"
        case .on: return "Ollama is on"
        case .off: return "Ollama is off"
        }
    }

    private var tint: Color {
        switch ollama.status {
        case .starting: return Color(hex: "C99A3B")
        case .on: return Color(hex: "4B7A52")
        case .off: return Color(hex: "B9534A")
        }
    }

    var body: some View {
        VStack(spacing: 5) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.Hairline.opacity(0.7))
                    switch ollama.status {
                    case .on:
                        Capsule()
                            .fill(tint)
                            .frame(width: geo.size.width)
                    case .off:
                        Capsule()
                            .fill(tint)
                            .frame(width: geo.size.width * 0.08)
                    case .starting:
                        TimelineView(.animation) { context in
                            let t = context.date.timeIntervalSinceReferenceDate
                            let barWidth = geo.size.width * 0.32
                            let travel = max(geo.size.width - barWidth, 0)
                            let progress = (t * 0.55).truncatingRemainder(dividingBy: 1)
                            Capsule()
                                .fill(tint)
                                .frame(width: barWidth)
                                .offset(x: travel * progress)
                        }
                    }
                }
            }
            .frame(height: 5)
            .clipShape(Capsule())
            .animation(.easeInOut(duration: 0.3), value: ollama.status)

            HStack(spacing: 5) {
                Circle()
                    .fill(tint)
                    .frame(width: 6, height: 6)
                Text(label)
                    .font(.pucho(10.5, .medium))
                    .foregroundStyle(Color.Muted)
                Spacer()
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .frame(maxWidth: 760)
    }
}

struct TypingBubble: View {
    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            RobotView(size: 26)
            TypingDots()
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color.AssistantBubble)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Color.Hairline, lineWidth: 1)
                )
            Spacer()
        }
        .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .leading)))
    }
}
