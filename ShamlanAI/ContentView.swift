import SwiftUI
import UIKit
import PhotosUI
import AVKit
import UniformTypeIdentifiers

struct ContentView: View {
    var body: some View {
        TabView {
            ChatView()
                .tabItem { Label("الدردشة", systemImage: "bubble.left.and.bubble.right.fill") }
            ShamlanLinksView()
                .tabItem { Label("بوتات شملان", systemImage: "paperplane.fill") }
            ToolsView()
                .tabItem { Label("الأدوات", systemImage: "wrench.and.screwdriver.fill") }
            AboutView()
                .tabItem { Label("عن التطبيق", systemImage: "info.circle.fill") }
        }
        .tint(.cyan)
    }
}

struct AboutView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("شملان AI") {
                    Text("مساعد ذكاء اصطناعي باللهجة البدوية والإنجليزية. أهم ميزة: زر «🎙️ تكلّم مع شملان» لمحادثة صوتية كاملة يسمّعك وينطق رده ويرجع يسمّعك، مع دردشة وصور وملفات وفيديو وأدوات سريعة.")
                    Link("📣 قناة تلجرام @xrsm7", destination: URL(string: "https://t.me/xrsm7")!)
                    Link("👤 يوزر تلجرام @isglg0", destination: URL(string: "https://t.me/isglg0")!)
                    Link("🤖 بوت Everything AI ‏@AIGLGis0bot",
                         destination: URL(string: "https://t.me/AIGLGis0bot")!)
                }
                Section("الحقوق") {
                    Text("حقوق شملان © يوزر تلجرام @isglg0 | قناة تلجرام @xrsm7")
                        .font(.footnote.bold())
                }
                Section("حدود التطبيق بصراحة") {
                    Text("التطبيق يساعدك بالدردشة والصوت وقراءة نص الصور والملفات النصية وعرض الفيديو والأدوات، "
                         + "بس ما يقدر يسوي كل شي يسويه الوكيل على السيرفر: ما يتحكم بأجهزة ولا يشغّل بوتات ولا يبني مواقع.")
                        .font(.footnote)
                    Text("خدمة الذكاء مجانية، ممكن تتأخر أو تتعطل أحياناً أو تجاوب غلط. "
                         + "الملفات الكبيرة والثنائية تنعرض معلوماتها بس، والفيديو ينعرض بدون فهم محتواه.")
                        .font(.footnote)
                    Text("أسئلتك تروح لخدمة ذكاء خارجية، فلا ترسل بيانات حساسة أو كلمات سر.")
                        .font(.footnote)
                }
            }
            .navigationTitle("عن التطبيق")
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

struct ChatView: View {
    @StateObject private var viewModel = ChatViewModel()
    @StateObject private var voice = VoiceManager()
    @State private var photoItem: PhotosPickerItem?
    @State private var videoItem: PhotosPickerItem?
    @State private var showPhotoPicker = false
    @State private var showVideoPicker = false
    @State private var showCamera = false
    @State private var showFileImporter = false
    @State private var showVoiceChat = false

    private let suggestions = [
        "من أنت؟",
        "اكتب لي قصيدة عن البر",
        "علّمني كلمات إنجليزية للسفر",
        "عطني فكرة مشروع صغير",
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                linksBar
                voiceChatButton
                messagesList
                if viewModel.messages.count <= 1 {
                    suggestionsBar
                }
                inputBar
                Text("حقوق شملان © @isglg0 | @xrsm7")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.45))
                    .padding(.bottom, 4)
            }
            .background(
                LinearGradient(colors: [Color(red: 0.05, green: 0.05, blue: 0.16),
                                        Color(red: 0.16, green: 0.05, blue: 0.30)],
                               startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
            )
            .navigationTitle("شملان AI")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        viewModel.reset()
                    } label: {
                        Image(systemName: "square.and.pencil")
                    }
                    .accessibilityLabel("محادثة جديدة")
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .fullScreenCover(isPresented: $showVoiceChat) {
            VoiceChatView(viewModel: viewModel, voice: voice)
        }
        .photosPicker(isPresented: $showPhotoPicker, selection: $photoItem, matching: .images)
        .photosPicker(isPresented: $showVideoPicker, selection: $videoItem, matching: .videos)
        .sheet(isPresented: $showCamera) {
            CameraPicker { image in
                viewModel.sendImage(image)
            }
        }
        .fileImporter(isPresented: $showFileImporter,
                      allowedContentTypes: [.item],
                      allowsMultipleSelection: false) { result in
            if case .success(let urls) = result, let url = urls.first {
                viewModel.sendFile(url: url)
            }
        }
        .onChange(of: photoItem) { item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    viewModel.sendImage(image)
                }
                photoItem = nil
            }
        }
        .onChange(of: videoItem) { item in
            guard let item else { return }
            Task {
                if let movie = try? await item.loadTransferable(type: MovieFile.self) {
                    viewModel.sendVideo(url: movie.url)
                }
                videoItem = nil
            }
        }
        .onChange(of: voice.transcript) { text in
            if voice.isListening {
                viewModel.input = text
            }
        }
    }

    /// أهم ميزة: محادثة صوتية كاملة، زر كبير واضح أعلى الشاشة.
    private var voiceChatButton: some View {
        Button {
            if voice.isListening { voice.stopListening() }
            if voice.isSpeaking { voice.stopSpeaking() }
            showVoiceChat = true
        } label: {
            Label("🎙️ تكلّم مع شملان", systemImage: "waveform")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(LinearGradient(colors: [.cyan, .purple],
                                           startPoint: .leading, endPoint: .trailing))
                .foregroundColor(.white)
                .clipShape(Capsule())
                .shadow(color: .cyan.opacity(0.5), radius: 10)
        }
        .padding(.horizontal)
        .padding(.bottom, 8)
        .accessibilityLabel("تكلّم مع شملان، محادثة صوتية كاملة")
    }

    private var linksBar: some View {
        HStack(spacing: 14) {
            linkButton(title: "📣 القناة @xrsm7", url: "https://t.me/xrsm7")
            linkButton(title: "🤖 البوت", url: "https://t.me/AIGLGis0bot")
            linkButton(title: "👤 @isglg0", url: "https://t.me/isglg0")
        }
        .padding(.vertical, 8)
    }

    private func linkButton(title: String, url: String) -> some View {
        Link(title, destination: URL(string: url)!)
            .font(.footnote.bold())
            .foregroundColor(.cyan)
    }

    private var messagesList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(viewModel.messages) { message in
                        MessageBubble(message: message, voice: voice)
                            .id(message.id)
                    }
                    if viewModel.isTyping {
                        HStack {
                            TypingIndicator()
                            Spacer()
                        }
                        .id("typing")
                    }
                }
                .padding()
            }
            .onChange(of: viewModel.messages.count) { _ in
                scrollToBottom(proxy)
            }
            .onChange(of: viewModel.isTyping) { _ in
                scrollToBottom(proxy)
            }
        }
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        withAnimation(.easeOut(duration: 0.25)) {
            if viewModel.isTyping {
                proxy.scrollTo("typing", anchor: .bottom)
            } else if let last = viewModel.messages.last {
                proxy.scrollTo(last.id, anchor: .bottom)
            }
        }
    }

    private var suggestionsBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(suggestions, id: \.self) { suggestion in
                    Button(suggestion) {
                        viewModel.send(suggestion)
                    }
                    .font(.footnote)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Color.white.opacity(0.12))
                    .foregroundColor(.white)
                    .clipShape(Capsule())
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 6)
        }
    }

    private var inputBar: some View {
        VStack(spacing: 4) {
            HStack(spacing: 18) {
                attachButton(icon: voice.isListening ? "mic.fill" : "mic",
                             label: "إدخال صوتي",
                             color: voice.isListening ? .red : .cyan) {
                    voice.toggleListening(arabic: true)
                }
                attachButton(icon: "photo", label: "رفع صورة") { showPhotoPicker = true }
                attachButton(icon: "camera", label: "تصوير") { showCamera = true }
                attachButton(icon: "doc", label: "رفع ملف") { showFileImporter = true }
                attachButton(icon: "video", label: "رفع فيديو") { showVideoPicker = true }
                Spacer()
            }
            HStack(alignment: .bottom, spacing: 8) {
                TextField(voice.isListening ? "أسمعك… تكلم" : "اكتب سؤالك هنا…",
                          text: $viewModel.input, axis: .vertical)
                    .lineLimit(1...4)
                    .padding(10)
                    .background(Color.white.opacity(0.10))
                    .cornerRadius(18)
                    .foregroundColor(.white)
                Button {
                    if voice.isListening { voice.stopListening() }
                    viewModel.send()
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 34))
                        .foregroundColor(viewModel.isTyping ? .gray : .cyan)
                }
                .disabled(viewModel.isTyping)
                .accessibilityLabel("إرسال")
            }
            Text("أسئلتك تروح لخدمة ذكاء خارجية، فلا ترسل بيانات حساسة أو كلمات سر.")
                .font(.caption2)
                .foregroundColor(.white.opacity(0.55))
        }
        .padding(.horizontal)
        .padding(.bottom, 6)
    }

    private func attachButton(icon: String, label: String,
                              color: Color = .cyan,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(color)
        }
        .accessibilityLabel(label)
    }
}

/// ملف فيديو من مكتبة الصور.
struct MovieFile: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { movie in
            SentTransferredFile(movie.url)
        } importing: { received in
            let destination = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString + "-"
                                        + received.file.lastPathComponent)
            try FileManager.default.copyItem(at: received.file, to: destination)
            return MovieFile(url: destination)
        }
    }
}

struct MessageBubble: View {
    let message: ChatMessage
    @ObservedObject var voice: VoiceManager

    private var isUser: Bool { message.role == .user }

    var body: some View {
        HStack {
            if isUser { Spacer(minLength: 40) }
            VStack(alignment: isUser ? .trailing : .leading, spacing: 6) {
                switch message.kind {
                case .image(let data):
                    if let image = UIImage(data: data) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: 220, maxHeight: 220)
                            .cornerRadius(14)
                    }
                case .video(let url):
                    VideoPlayer(player: AVPlayer(url: url))
                        .frame(width: 240, height: 160)
                        .cornerRadius(14)
                case .text:
                    EmptyView()
                }
                Text(message.text)
                    .foregroundColor(.white)
                    .textSelection(.enabled)
                if !isUser {
                    Button {
                        voice.speak(message.text)
                    } label: {
                        Label(voice.isSpeaking ? "إيقاف" : "اسمع الرد",
                              systemImage: voice.isSpeaking ? "stop.circle" : "speaker.wave.2")
                            .font(.caption)
                            .foregroundColor(.cyan)
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(isUser
                        ? Color(red: 0.45, green: 0.20, blue: 0.85)
                        : Color.white.opacity(0.14))
            .cornerRadius(18)
            .contextMenu {
                Button {
                    UIPasteboard.general.string = message.text
                } label: {
                    Label("نسخ", systemImage: "doc.on.doc")
                }
            }
            if !isUser { Spacer(minLength: 40) }
        }
    }
}

struct TypingIndicator: View {
    @State private var phase = 0

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(Color.white.opacity(phase == index ? 0.95 : 0.35))
                    .frame(width: 8, height: 8)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color.white.opacity(0.14))
        .cornerRadius(18)
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 350_000_000)
                phase = (phase + 1) % 3
            }
        }
    }
}
