import Foundation

/// خدمة الذكاء المجانية نفسها المستخدمة في بوت Everything AI (Pollinations).
/// لا توجد أي مفاتيح سرية في التطبيق.
enum AIService {
    private static let models = ["openai-fast", "openai"]
    private static let systemPrompt = """
    أنت شملان، مساعد ذكاء اصطناعي ودود. جاوب باللهجة البدوية إذا كلمك المستخدم بالعربي، \
    وبالإنجليزية إذا كلمك بالإنجليزية. خلك مختصر وواضح ومفيد، وإذا ما تأكدت من جواب قل إنك ما تأكدت. \
    قناة تلجرام @xrsm7 ويوزر تلجرام @isglg0 وبوت Everything AI هو @AIGLGis0bot.
    """

    /// يرجع نص الرد، أو nil إذا فشلت الخدمة.
    static func ask(question: String, history: [ChatMessage]) async -> String? {
        var context = ""
        for message in history.suffix(4) {
            let who = message.role == .user ? "المستخدم" : "شملان"
            context += "\(who): \(String(message.text.prefix(300)))\n"
        }
        let prompt = context + "المستخدم: " + question + "\nشملان:"

        for model in models {
            if let answer = await request(prompt: prompt, model: model) {
                return answer
            }
        }
        return nil
    }

    private static func request(prompt: String, model: String) async -> String? {
        let trimmed = String(prompt.prefix(3500))
        var allowed = CharacterSet.urlPathAllowed
        allowed.remove(charactersIn: "/?#")
        guard let encoded = trimmed.addingPercentEncoding(
            withAllowedCharacters: allowed) else {
            return nil
        }
        var components = URLComponents()
        components.scheme = "https"
        components.host = "text.pollinations.ai"
        components.percentEncodedPath = "/" + encoded
        components.queryItems = [
            URLQueryItem(name: "model", value: model),
            URLQueryItem(name: "system", value: systemPrompt),
            URLQueryItem(name: "referrer", value: "shamlan-ai-ios"),
        ]
        guard let url = components.url else { return nil }

        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.setValue("ShamlanAI-iOS/1.0", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse,
                  (200..<300).contains(http.statusCode),
                  let raw = String(data: data, encoding: .utf8) else {
                return nil
            }
            let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            let lower = text.lowercased()
            guard text.count >= 2,
                  !lower.hasPrefix("<!doctype"),
                  !lower.hasPrefix("<html"),
                  !lower.hasPrefix("error") else {
                return nil
            }
            return text
        } catch {
            return nil
        }
    }
}
