import Foundation
import UIKit

@MainActor
final class ChatViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var input: String = ""
    @Published var isTyping: Bool = false

    init() {
        reset()
    }

    func reset() {
        messages = [
            ChatMessage(role: .assistant,
                        text: "👋 يا هلا بك! أنا شملان. اسألني أي شي، أو ارفع صورة أو ملف أو فيديو، أو كلّمني بصوتك.")
        ]
        input = ""
        isTyping = false
    }

    func send(_ rawText: String? = nil) {
        let question = (rawText ?? input)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !isTyping else { return }
        input = ""
        messages.append(ChatMessage(role: .user, text: question))

        if let local = LocalAnswers.answer(for: question) {
            messages.append(ChatMessage(role: .assistant, text: local))
            return
        }
        askAI(question)
    }

    /// لوضع المحادثة الصوتية: يضيف السؤال والرد للمحادثة ويرجع نص الرد لنطقه.
    func answer(for question: String) async -> String {
        messages.append(ChatMessage(role: .user, text: question))
        if let local = LocalAnswers.answer(for: question) {
            messages.append(ChatMessage(role: .assistant, text: local))
            return local
        }
        isTyping = true
        let history = messages
        let answer = await AIService.ask(question: question, history: history)
            ?? LocalAnswers.failureMessage
        isTyping = false
        messages.append(ChatMessage(role: .assistant, text: answer))
        return answer
    }

    private func askAI(_ question: String, displayFailure: Bool = true) {
        isTyping = true
        let history = messages
        Task {
            let answer = await AIService.ask(question: question, history: history)
            isTyping = false
            if let answer {
                messages.append(ChatMessage(role: .assistant, text: answer))
            } else if displayFailure {
                messages.append(ChatMessage(role: .assistant,
                                            text: LocalAnswers.failureMessage))
            }
        }
    }

    // MARK: - صورة

    func sendImage(_ image: UIImage) {
        guard !isTyping,
              let data = image.jpegData(compressionQuality: 0.8) else { return }
        let prompt = input.trimmingCharacters(in: .whitespacesAndNewlines)
        input = ""
        messages.append(ChatMessage(role: .user,
                                    text: prompt.isEmpty ? "📷 صورة" : prompt,
                                    kind: .image(data)))
        isTyping = true
        Task {
            let extracted = await MediaHelpers.recognizeText(in: image)
            isTyping = false
            if extracted.isEmpty {
                messages.append(ChatMessage(
                    role: .assistant,
                    text: "📷 وصلتني الصورة، بس ما لقيت فيها نص أقراه على الجهاز. "
                        + "اكتب لي وش تبي تعرف عنها، وإذا فيها كلام صوّرها أوضح."))
                return
            }
            messages.append(ChatMessage(
                role: .assistant,
                text: "📷 النص اللي قريته من الصورة:\n\(extracted)"))
            let ask = prompt.isEmpty
                ? "اشرح لي ذا النص باختصار:\n\(extracted)"
                : "\(prompt)\n\nالنص المستخرج من الصورة:\n\(extracted)"
            askAI(ask)
        }
    }

    // MARK: - ملف

    func sendFile(url: URL) {
        guard !isTyping else { return }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }

        let name = url.lastPathComponent
        let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size]
            as? NSNumber)?.doubleValue ?? 0
        let sizeText = String(format: "%.1f", size / 1024)
        messages.append(ChatMessage(role: .user, text: "📄 \(name) (\(sizeText) KB)"))

        let textExtensions: Set<String> = [
            "txt", "md", "py", "js", "ts", "html", "htm", "css", "json",
            "swift", "c", "cpp", "h", "java", "php", "rb", "go", "rs",
            "sh", "xml", "yml", "yaml", "csv", "log",
        ]
        guard textExtensions.contains(url.pathExtension.lowercased()) else {
            messages.append(ChatMessage(
                role: .assistant,
                text: "📄 ذا ملف \(url.pathExtension.uppercased())، أقدر أعرض معلوماته بس: "
                    + "الاسم \(name) والحجم \(sizeText) KB. الملفات النصية والكود أقراها وألخّصها لك."))
            return
        }
        guard size <= 2 * 1024 * 1024,
              let content = try? String(contentsOf: url, encoding: .utf8) else {
            messages.append(ChatMessage(
                role: .assistant,
                text: "⚠️ ما قدرت أقرا الملف: يمكن كبير (أكثر من 2MB) أو ترميزه غير مدعوم."))
            return
        }
        let excerpt = String(content.prefix(6000))
        messages.append(ChatMessage(
            role: .assistant,
            text: "📄 قريت الملف (\(content.count) حرف). ألخّصه لك الحين…"))
        askAI("لخّص واشرح محتوى ذا الملف (\(name)) باختصار:\n\(excerpt)")
    }

    // MARK: - فيديو

    func sendVideo(url: URL) {
        guard !isTyping else { return }
        // نسخ الفيديو لمجلد التطبيق عشان يبقى قابل للتشغيل
        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString + "-" + url.lastPathComponent)
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard (try? FileManager.default.copyItem(at: url, to: destination)) != nil else {
            messages.append(ChatMessage(role: .assistant,
                                        text: "⚠️ ما قدرت أفتح الفيديو ذا."))
            return
        }
        messages.append(ChatMessage(role: .user, text: "🎬 فيديو", kind: .video(destination)))
        Task {
            let info = await MediaHelpers.videoInfo(url: destination)
            messages.append(ChatMessage(
                role: .assistant,
                text: "🎬 وصل الفيديو: مدته \(MediaHelpers.formatDuration(info.duration)) "
                    + "وحجمه \(String(format: "%.1f", info.sizeMB)) MB. "
                    + "شغّله من المشغّل فوق. أنا ما أقدر أشوف محتواه، اكتب لي وش تبي عنه."))
        }
    }
}
