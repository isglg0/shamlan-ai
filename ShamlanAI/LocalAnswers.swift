import Foundation

/// ردود محلية فورية للتحيات والأسئلة الشائعة، وتُستخدم أيضاً عند فشل الخدمة.
enum LocalAnswers {
    static func answer(for question: String) -> String? {
        let q = question.trimmingCharacters(in: .whitespacesAndNewlines)
        let low = q.lowercased()

        let greetings = ["السلام عليكم", "سلام", "هلا", "مرحبا", "هاي", "hi",
                         "hello", "شلونك", "كيفك", "كيف حالك", "how are you"]
        if greetings.contains(where: { low == $0 || low.hasPrefix($0 + " ") }) {
            if low == "hi" || low == "hello" || low.hasPrefix("how are you") {
                return "👋 Hey! I'm Shamlan, doing great. What do you need today?"
            }
            return "👋 يا هلا بك! أنا شملان، بخير والحمد لله. وش تحتاج اليوم؟ اكتبه لي وأسويه لك."
        }

        let whoAreYou = ["من انت", "من أنت", "وش انت", "ايش انت", "عرف عن نفسك",
                         "عرّف عن نفسك", "who are you", "وش اسمك", "ايش اسمك"]
        if whoAreYou.contains(where: { low.contains($0) }) {
            return "أنا شملان 🤖 مساعدك الذكي. أجاوب على أسئلتك وأساعدك بالكتابة والدراسة والأفكار. "
                + "قناتي بتلجرام @xrsm7 وبوتي @AIGLGis0bot."
        }

        if low.contains("كم الساعة") || low.contains("وش الوقت") || low.contains("ايش الوقت") {
            let formatter = DateFormatter()
            formatter.dateFormat = "HH:mm"
            return "🕐 الوقت الحين: \(formatter.string(from: Date()))"
        }

        if low.contains("تاريخ اليوم") || low.contains("وش التاريخ") || low.contains("اليوم كم") {
            let formatter = DateFormatter()
            formatter.dateStyle = .full
            formatter.locale = Locale(identifier: "ar")
            return "📅 اليوم: \(formatter.string(from: Date()))"
        }

        if low.contains("قناتك") || low.contains("قناة تلجرام") || low.contains("يوزرك") {
            return "📣 قناة تلجرام: @xrsm7\n👤 يوزر تلجرام: @isglg0\n🤖 بوت Everything AI: @AIGLGis0bot"
        }

        return nil
    }

    static let failureMessage =
        "⚠️ ما قدرت أوصل لخدمة الذكاء الحين، يمكن النت ضعيف أو الخدمة مشغولة. جرّب مرة ثانية بعد شوي."
}
