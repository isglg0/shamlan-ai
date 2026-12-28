import Foundation
import Speech
import AVFoundation

/// إدخال صوتي (عربي/إنجليزي) ونطق الردود.
@MainActor
final class VoiceManager: NSObject, ObservableObject {
    @Published var isListening = false
    @Published var isSpeaking = false
    @Published var transcript = ""
    /// رسالة خطأ عربية قصيرة (أذونات أو خدمة تعرّف الكلام).
    @Published var errorMessage: String?
    /// يُستدعى عند انتهاء النطق أو مقاطعته (لوضع المحادثة الصوتية).
    var onSpeechFinished: (() -> Void)?

    private var recognizer: SFSpeechRecognizer?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()
    private let synthesizer = AVSpeechSynthesizer()

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func toggleListening(arabic: Bool) {
        if isListening {
            stopListening()
        } else {
            startListening(arabic: arabic)
        }
    }

    func startListening(arabic: Bool) {
        errorMessage = nil
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            guard status == .authorized else {
                Task { @MainActor in
                    self?.errorMessage = "ما عندي إذن التعرّف على الكلام. فعّله من إعدادات الآيفون."
                }
                return
            }
            AVAudioSession.sharedInstance().requestRecordPermission { granted in
                guard granted else {
                    Task { @MainActor in
                        self?.errorMessage = "ما عندي إذن الميكروفون. فعّله من إعدادات الآيفون."
                    }
                    return
                }
                Task { @MainActor in
                    self?.beginRecognition(arabic: arabic)
                }
            }
        }
    }

    private func beginRecognition(arabic: Bool) {
        recognizer = SFSpeechRecognizer(
            locale: Locale(identifier: arabic ? "ar-SA" : "en-US"))
        guard let recognizer, recognizer.isAvailable else {
            errorMessage = "خدمة التعرّف على الكلام مو متاحة الحين، جرّب بعد شوي."
            return
        }

        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.record, mode: .measurement, options: .duckOthers)
        try? session.setActive(true, options: .notifyOthersOnDeactivation)

        request = SFSpeechAudioBufferRecognitionRequest()
        guard let request else { return }
        request.shouldReportPartialResults = true

        let input = audioEngine.inputNode
        let format = input.outputFormat(forBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }
        audioEngine.prepare()
        do {
            try audioEngine.start()
        } catch {
            errorMessage = "ما قدرت أشغّل الميكروفون، جرّب مرة ثانية."
            return
        }
        isListening = true
        transcript = ""

        task = recognizer.recognitionTask(with: request) { [weak self] result, error in
            Task { @MainActor in
                if let result {
                    self?.transcript = result.bestTranscription.formattedString
                }
                if error != nil || (result?.isFinal ?? false) {
                    self?.stopListening()
                }
            }
        }
    }

    func stopListening() {
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task?.cancel()
        request = nil
        task = nil
        isListening = false
        try? AVAudioSession.sharedInstance().setActive(false)
    }

    /// زر «اسمع الرد» بالدردشة: ينطق، وإن كان ينطق يوقف.
    func speak(_ text: String) {
        if isSpeaking {
            stopSpeaking()
            return
        }
        speakAloud(text)
    }

    /// نطق فوري يقاطع أي نطق جارٍ (وضع المحادثة الصوتية).
    func speakAloud(_ text: String) {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        let clean = text.replacingOccurrences(
            of: "[\\p{So}\\p{Sk}]", with: "", options: .regularExpression)
        let utterance = AVSpeechUtterance(string: clean)
        let isArabic = clean.unicodeScalars.contains { (0x0600...0x06FF).contains($0.value) }
        utterance.voice = AVSpeechSynthesisVoice(language: isArabic ? "ar-SA" : "en-US")
        utterance.rate = 0.5
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        try? AVAudioSession.sharedInstance().setActive(true)
        isSpeaking = true
        synthesizer.speak(utterance)
    }

    func stopSpeaking() {
        synthesizer.stopSpeaking(at: .immediate)
        isSpeaking = false
    }
}

extension VoiceManager: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didFinish utterance: AVSpeechUtterance
    ) {
        Task { @MainActor in
            self.isSpeaking = false
            self.onSpeechFinished?()
        }
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didCancel utterance: AVSpeechUtterance
    ) {
        Task { @MainActor in
            self.isSpeaking = false
            self.onSpeechFinished?()
        }
    }
}
