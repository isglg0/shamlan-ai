import SwiftUI
import UIKit
import CoreImage.CIFilterBuiltins

struct ToolsView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("أدوات سريعة") {
                    NavigationLink("🧮 آلة حاسبة") { CalculatorView() }
                    NavigationLink("🔑 مولّد كلمات سر") { PasswordView() }
                    NavigationLink("🔳 توليد QR") { QRView() }
                    NavigationLink("💱 تحويل عملات تقريبي") { CurrencyView() }
                    NavigationLink("📝 ملاحظاتي") { NotesView() }
                }
                Section {
                    Text("ذي أدوات تشتغل على جهازك مباشرة، بدون نت.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("الأدوات")
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

struct CalculatorView: View {
    @State private var expression = ""
    @State private var result = ""

    var body: some View {
        VStack(spacing: 16) {
            TextField("مثال: 12 * (3 + 4)", text: $expression)
                .keyboardType(.numbersAndPunctuation)
                .textFieldStyle(.roundedBorder)
                .multilineTextAlignment(.leading)
            Button("احسب") {
                result = calculate(expression)
            }
            .buttonStyle(.borderedProminent)
            if !result.isEmpty {
                Text(result).font(.title2.bold())
            }
            Spacer()
        }
        .padding()
        .navigationTitle("آلة حاسبة")
    }

    private func calculate(_ raw: String) -> String {
        let cleaned = raw.replacingOccurrences(of: "×", with: "*")
            .replacingOccurrences(of: "÷", with: "/")
            .replacingOccurrences(of: ",", with: ".")
        let allowed = CharacterSet(charactersIn: "0123456789+-*/.() ")
        guard !cleaned.isEmpty,
              cleaned.unicodeScalars.allSatisfy({ allowed.contains($0) }) else {
            return "⚠️ اكتب عملية حسابية بس، مثل 5 + 3 * 2"
        }
        let expr = NSExpression(format: cleaned)
        if let value = expr.expressionValue(with: nil, context: nil) as? NSNumber {
            let number = value.doubleValue
            if number == number.rounded() && abs(number) < 1e15 {
                return "= \(Int(number))"
            }
            return "= \(String(format: "%.6g", number))"
        }
        return "⚠️ ما قدرت أحسبها، تأكد من العملية."
    }
}

struct PasswordView: View {
    @State private var length = 16.0
    @State private var password = ""

    var body: some View {
        VStack(spacing: 16) {
            Text("الطول: \(Int(length))")
            Slider(value: $length, in: 8...40, step: 1)
            Button("ولّد كلمة سر") {
                password = generate(Int(length))
            }
            .buttonStyle(.borderedProminent)
            if !password.isEmpty {
                Text(password)
                    .font(.system(.body, design: .monospaced))
                    .textSelection(.enabled)
                Button("نسخ") {
                    UIPasteboard.general.string = password
                }
            }
            Spacer()
        }
        .padding()
        .navigationTitle("مولّد كلمات سر")
    }

    private func generate(_ count: Int) -> String {
        let chars = Array("ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789!@#$%^&*")
        return String((0..<count).compactMap { _ in chars.randomElement() })
    }
}

struct QRView: View {
    @State private var text = ""
    @State private var image: UIImage?

    var body: some View {
        VStack(spacing: 16) {
            TextField("اكتب نص أو رابط", text: $text)
                .textFieldStyle(.roundedBorder)
            Button("سوّي QR") {
                image = makeQR(text)
            }
            .buttonStyle(.borderedProminent)
            if let image {
                Image(uiImage: image)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 220, height: 220)
                    .background(Color.white)
                    .cornerRadius(12)
            }
            Spacer()
        }
        .padding()
        .navigationTitle("توليد QR")
    }

    private func makeQR(_ string: String) -> UIImage? {
        guard !string.isEmpty else { return nil }
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }
        let scaled = output.transformed(by: CGAffineTransform(scaleX: 10, y: 10))
        let context = CIContext()
        guard let cg = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cg)
    }
}

struct CurrencyView: View {
    // أسعار تقريبية ثابتة، مو مباشرة
    private let rates: [(String, Double)] = [
        ("دولار أمريكي", 1.0), ("دينار أردني", 0.71), ("ريال سعودي", 3.75),
        ("درهم إماراتي", 3.67), ("جنيه مصري", 48.0), ("يورو", 0.92),
    ]
    @State private var amount = "100"
    @State private var from = 0
    @State private var to = 1

    var body: some View {
        Form {
            Section("المبلغ") {
                TextField("المبلغ", text: $amount)
                    .keyboardType(.decimalPad)
                Picker("من", selection: $from) {
                    ForEach(rates.indices, id: \.self) { Text(rates[$0].0).tag($0) }
                }
                Picker("إلى", selection: $to) {
                    ForEach(rates.indices, id: \.self) { Text(rates[$0].0).tag($0) }
                }
            }
            Section("النتيجة التقريبية") {
                Text(converted)
                    .font(.title3.bold())
                Text("⚠️ ذي أسعار تقريبية ثابتة داخل التطبيق، مو أسعار مباشرة. تأكد من السعر الحقيقي قبل أي تحويل.")
                    .font(.footnote)
                    .foregroundColor(.orange)
            }
        }
        .navigationTitle("تحويل عملات")
    }

    private var converted: String {
        guard let value = Double(amount), rates[from].1 > 0 else { return "—" }
        let result = value / rates[from].1 * rates[to].1
        return String(format: "%.2f %@", result, rates[to].0)
    }
}

struct NotesView: View {
    @AppStorage("shamlanNotes") private var notes = ""

    var body: some View {
        VStack {
            TextEditor(text: $notes)
                .padding(8)
                .background(Color.white.opacity(0.06))
                .cornerRadius(12)
            Text("ملاحظاتك تنحفظ على جهازك بس.")
                .font(.footnote)
                .foregroundColor(.secondary)
        }
        .padding()
        .navigationTitle("ملاحظاتي")
    }
}
