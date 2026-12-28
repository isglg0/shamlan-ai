import SwiftUI

/// قسم «بوتات شملان» والمواقع: بطاقات قابلة للضغط تفتح الروابط.
struct ShamlanLinksView: View {
    @AppStorage("shamlanLinksArabic") private var arabic = true

    private struct Item: Identifiable {
        let id = UUID()
        let icon: String
        let nameAr: String
        let nameEn: String
        let descAr: String
        let descEn: String
        let url: String
    }

    private let bots: [Item] = [
        Item(icon: "📣", nameAr: "قناة تلجرام @xrsm7", nameEn: "Telegram Channel @xrsm7",
             descAr: "جديد شملان وخدماته", descEn: "Shamlan news and services",
             url: "https://t.me/xrsm7"),
        Item(icon: "🤖", nameAr: "بوت Everything AI ‏@AIGLGis0bot", nameEn: "Everything AI Bot @AIGLGis0bot",
             descAr: "مساعد ذكاء وخدمات كثيرة بتلجرام", descEn: "AI assistant and many services on Telegram",
             url: "https://t.me/AIGLGis0bot"),
        Item(icon: "🔐", nameAr: "بوت تشفير بايثون @Shhglg0bot", nameEn: "Python Encryption Bot @Shhglg0bot",
             descAr: "تشفير وفك تشفير أدوات بايثون", descEn: "Encrypt and decrypt Python tools",
             url: "https://t.me/Shhglg0bot"),
        Item(icon: "🔧", nameAr: "بوت تصليح الكود @ISITGLGBOT", nameEn: "Code Repair Bot @ISITGLGBOT",
             descAr: "يصلح ملفاتك ويصنع لك كود", descEn: "Fixes your files and writes code for you",
             url: "https://t.me/ISITGLGBOT"),
        Item(icon: "👤", nameAr: "يوزر تلجرام @isglg0", nameEn: "Telegram @isglg0",
             descAr: "للتواصل وطلب الخدمات", descEn: "Contact and service orders",
             url: "https://t.me/isglg0"),
        Item(icon: "📸", nameAr: "إنستغرام @wivt", nameEn: "Instagram @wivt",
             descAr: "حساب شملان على إنستغرام", descEn: "Shamlan on Instagram",
             url: "https://www.instagram.com/wivt/"),
    ]

    private let sites: [Item] = [
        Item(icon: "🌐", nameAr: "موقع Everything AI", nameEn: "Everything AI Website",
             descAr: "دردشة وخدمات وتنزيل فيديو من الروابط المباشرة",
             descEn: "Chat, services and direct-link video download",
             url: "https://muse.ai/s/everything-ai-xnxl6xlxixxf6txsn/3TuAHHMtBHo3vx3P6X-TFtOXtEMRQHH62_U-0SqshP4"),
        Item(icon: "🖥️", nameAr: "موقع استضافة شملان", nameEn: "Shamlan Hosting",
             descAr: "ارفع موقعك أو أداتك وشغّلها برابط عام",
             descEn: "Upload your site or tool and run it with a public link",
             url: "https://shamlan-hosting.serveousercontent.com/shamlan-hosting/"),
        Item(icon: "🔗", nameAr: "صفحة الروابط «حياك الله»", nameEn: "Links Page “Welcome”",
             descAr: "كل روابط شملان وخدماته بمكان واحد",
             descEn: "All Shamlan links and services in one place",
             url: "https://muse.ai/s/rwbt-shmln-nxw6xmhodxwxcxoxj/qvMMkyE7MiyUpiNHvydrQ3hpH9gwcCY_FmQjeE6RCuU"),
    ]

    var body: some View {
        NavigationStack {
            List {
                Section(arabic ? "بوتات شملان" : "Shamlan Bots") {
                    ForEach(bots) { item in
                        card(item)
                    }
                }
                Section(arabic ? "مواقع شملان" : "Shamlan Websites") {
                    ForEach(sites) { item in
                        card(item)
                    }
                }
                Section {
                    Text(arabic ? "حقوق شملان © @isglg0 | @xrsm7"
                                : "Shamlan © @isglg0 | @xrsm7")
                        .font(.footnote.bold())
                }
            }
            .navigationTitle(arabic ? "بوتات شملان" : "Shamlan Bots")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(arabic ? "English" : "العربية") {
                        arabic.toggle()
                    }
                }
            }
        }
        .environment(\.layoutDirection, arabic ? .rightToLeft : .leftToRight)
    }

    private func card(_ item: Item) -> some View {
        Link(destination: URL(string: item.url)!) {
            HStack(spacing: 12) {
                Text(item.icon)
                    .font(.system(size: 28))
                VStack(alignment: .leading, spacing: 3) {
                    Text(arabic ? item.nameAr : item.nameEn)
                        .font(.headline)
                        .foregroundColor(.primary)
                    Text(arabic ? item.descAr : item.descEn)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                Spacer()
                Image(systemName: arabic ? "chevron.left" : "chevron.right")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 4)
        }
        .accessibilityLabel(arabic ? item.nameAr : item.nameEn)
    }
}
