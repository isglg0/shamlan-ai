import SwiftUI

/// وضع المحادثة الصوتية الكاملة: يسمّع، يفكّر، ينطق الرد، ويرجع يسمّع
/// بحلقة طبيعية لين يضغط المستخدم إيقاف. ذي أهم ميزة بالتطبيق.
struct VoiceChatView: View {
    @ObservedObject var viewModel: ChatViewModel
    @ObservedObject var voice: VoiceManager
    @Environment(\.dismiss) private var dismiss

    enum Phase {
        case listening   // يسمّع كلام المستخدم
        case thinking    // ينتظر رد الذكاء
        case speaking    // ينطق الرد
        case idle        // واقف (خطأ أو قبل البدء)
    }

    @State private var phase: Phase = .idle
    @State private var arabic = true
    @State private var userText = ""
    @State private var replyText = ""
    @State private var active = false
    @State private var silenceToken = 0
    @State private var pulse = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.05, green: 0.05, blue: 0.16),
                                    Color(red: 0.20, green: 0.06, blue: 0.36)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: 22) {
                header
                Spacer()
                orb
                Text(statusText)
                    .font(.title3.bold())
                    .foregroundColor(.white)
                texts
                Spacer()
                controls
                Text("حقوق شملان © @isglg0 | @xrsm7")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.45))
            }
            .padding()
        }
        .environment(\.layoutDirection, .rightToLeft)
        .onAppear { begin() }
        .onDisappear { end() }
        .onChange(of: voice.transcript) { text in
            guard active, phase == .listening else { return }
            userText = text
            scheduleSilenceCheck()
        }
        .onChange(of: voice.isListening) { listening in
            // انتهى الاستماع من نفسه (نتيجة نهائية أو خطأ) وعندنا كلام: أرسله
            guard active, phase == .listening, !listening else { return }
            if userText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                if voice.errorMessage == nil {
                    voice.errorMessage = "ما سمعت شي، قرّب من الميكروفون وجرّب مرة ثانية."
                }
                phase = .idle
            } else {
                submit()
            }
        }
    }

    // MARK: - الواجهة

    private var header: some View {
        HStack {
            Text("🎙️ تكلّم مع شملان")
                .font(.headline)
                .foregroundColor(.white)
            Spacer()
            Button(arabic ? "EN" : "عربي") {
                arabic.toggle()
                if phase == .listening {
                    phase = .idle
                    voice.stopListening()
                    startListening()
                }
            }
            .font(.footnote.bold())
            .foregroundColor(.cyan)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.white.opacity(0.12))
            .clipShape(Capsule())
        }
    }

    /// مؤشر بصري متحرك: ينبض بالاستماع، يدور بالتفكير، يتموّج بالكلام.
    private var orb: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { ring in
                Circle()
                    .stroke(orbColor.opacity(0.35 - Double(ring) * 0.1), lineWidth: 2)
                    .frame(width: 150 + CGFloat(ring) * 44,
                           height: 150 + CGFloat(ring) * 44)
                    .scaleEffect(pulse ? 1.08 : 0.94)
            }
            Circle()
                .fill(LinearGradient(colors: [orbColor, .purple],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 140, height: 140)
                .scaleEffect(pulse ? 1.06 : 0.97)
                .shadow(color: orbColor.opacity(0.7), radius: 28)
            Image(systemName: orbIcon)
                .font(.system(size: 52))
                .foregroundColor(.white)
        }
        .animation(.easeInOut(duration: phase == .thinking ? 0.45 : 0.9)
            .repeatForever(autoreverses: true), value: pulse)
        .onTapGesture { orbTapped() }
        .accessibilityLabel(statusText)
    }

    private var orbColor: Color {
        switch phase {
        case .listening: return .cyan
        case .thinking: return .orange
        case .speaking: return .green
        case .idle: return .gray
        }
    }

    private var orbIcon: String {
        switch phase {
        case .listening: return "mic.fill"
        case .thinking: return "brain.head.profile"
        case .speaking: return "speaker.wave.3.fill"
        case .idle: return "mic.slash.fill"
        }
    }

    private var statusText: String {
        switch phase {
        case .listening: return arabic ? "أسمعك… تكلّم" : "Listening… speak"
        case .thinking: return arabic ? "أفكّر…" : "Thinking…"
        case .speaking: return arabic ? "أتكلّم… اضغط الدائرة عشان تقاطعني"
                                        : "Speaking… tap the orb to interrupt"
        case .idle: return arabic ? "واقف" : "Stopped"
        }
    }

    private var texts: some View {
        VStack(spacing: 12) {
            if !userText.isEmpty {
                Text("🗣️ \(userText)")
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.white.opacity(0.12))
                    .cornerRadius(16)
            }
            if !replyText.isEmpty {
                ScrollView {
                    Text(replyText)
                        .foregroundColor(.white.opacity(0.92))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                }
                .frame(maxHeight: 170)
                .background(Color.white.opacity(0.07))
                .cornerRadius(16)
            }
            if let error = voice.errorMessage {
                Text("⚠️ \(error)")
                    .font(.footnote)
                    .foregroundColor(.orange)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var controls: some View {
        HStack(spacing: 16) {
            if phase == .idle {
                Button {
                    voice.errorMessage = nil
                    startListening()
                } label: {
                    Label("ابدأ الكلام", systemImage: "mic.fill")
                        .font(.headline)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 14)
                        .background(Color.cyan)
                        .foregroundColor(.black)
                        .clipShape(Capsule())
                }
            }
            Button {
                dismiss()
            } label: {
                Label("إيقاف المحادثة", systemImage: "stop.fill")
                    .font(.headline)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 14)
                    .background(Color.red.opacity(0.85))
                    .foregroundColor(.white)
                    .clipShape(Capsule())
            }
        }
    }

    // MARK: - حلقة المحادثة

    private func begin() {
        active = true
        pulse = true
        voice.onSpeechFinished = {
            // خلّص النطق: ارجع اسمّع من جديد
            guard active, phase == .speaking else { return }
            startListening()
        }
        startListening()
    }

    private func end() {
        active = false
        phase = .idle
        voice.onSpeechFinished = nil
        voice.stopListening()
        voice.stopSpeaking()
    }

    private func startListening() {
        guard active else { return }
        userText = ""
        voice.transcript = ""
        phase = .listening
        voice.startListening(arabic: arabic)
    }

    /// إذا سكت المستخدم ثانية وسبع أعشار، اعتبر كلامه خلّص وأرسله.
    private func scheduleSilenceCheck() {
        silenceToken += 1
        let token = silenceToken
        Task {
            try? await Task.sleep(nanoseconds: 1_700_000_000)
            guard active, phase == .listening, token == silenceToken,
                  !userText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            else { return }
            voice.stopListening()
            submit()
        }
    }

    private func submit() {
        let question = userText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard active, !question.isEmpty, phase != .thinking else { return }
        phase = .thinking
        replyText = ""
        Task {
            let answer = await viewModel.answer(for: question)
            guard active else { return }
            replyText = answer
            phase = .speaking
            voice.speakAloud(answer)
        }
    }

    /// مقاطعة: اضغط الدائرة أثناء النطق فيوقف ويبدأ يسمّعك،
    /// واضغطها أثناء الاستماع فيرسل كلامك على طول.
    private func orbTapped() {
        switch phase {
        case .speaking:
            phase = .idle
            voice.stopSpeaking()
            startListening()
        case .listening:
            if !userText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                voice.stopListening()
                submit()
            }
        case .idle:
            voice.errorMessage = nil
            startListening()
        case .thinking:
            break
        }
    }
}
