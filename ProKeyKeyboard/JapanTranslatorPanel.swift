import SwiftUI
import UIKit

struct JapanTranslatorPanel: View {
    var textDocumentProxy: UITextDocumentProxy
    var keyBgColor: Color
    var specialKeyBgColor: Color
    var keyTextColor: Color
    var onClose: () -> Void
    
    @State private var translatedPreview: String = ""
    @State private var isLoading: Bool = false
    
    private let jpTemplates = [
        "お疲れ様です。よろしくお願いします。",
        "申し訳ありませんが、本日お休みをいただいてもよろしいでしょうか。",
        "承知いたしました。ありがとうございます。",
        "確認いたしました。問題ございません。",
        "少々お待ちいただけますでしょうか。",
        "お値下げは可能でしょうか？"
    ]
    
    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text("🇯🇵 Dịch nhanh & Tiện ích Nhật")
                    .font(.system(size: 12, weight: .bold)).foregroundColor(.gray)
                Spacer()
                Button("Đóng", action: onClose).font(.system(size: 12, weight: .semibold))
            }.padding(.horizontal, 8)
            
            HStack(spacing: 6) {
                Button(action: translateInputToJapanese) {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                        Text("Dịch ô chat ➔ Nhật")
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .frame(maxWidth: .infinity).frame(height: 34)
                    .background(Color.blue).foregroundColor(.white).cornerRadius(7)
                }
                Button(action: translateClipboardToVietnamese) {
                    HStack(spacing: 4) {
                        Image(systemName: "doc.text.magnifyingglass")
                        Text("Dịch Copy ➔ Việt")
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .frame(maxWidth: .infinity).frame(height: 34)
                    .background(Color.green.opacity(0.85)).foregroundColor(.white).cornerRadius(7)
                }
            }.padding(.horizontal, 8)
            HStack(spacing: 6) {
                Button(action: { transformCurrentInput(fullWidth: true) }) {
                    Text("Đổi sang 全角 (Chữ rộng)")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(maxWidth: .infinity).frame(height: 28)
                        .background(specialKeyBgColor).foregroundColor(keyTextColor).cornerRadius(6)
                }
                Button(action: { transformCurrentInput(fullWidth: false) }) {
                    Text("Đổi sang 半角 (Chữ hẹp)")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(maxWidth: .infinity).frame(height: 28)
                        .background(specialKeyBgColor).foregroundColor(keyTextColor).cornerRadius(6)
                }
            }.padding(.horizontal, 8)
            
            if isLoading {
                ProgressView("Đang dịch...").font(.system(size: 12)).frame(height: 110)
            } else if !translatedPreview.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ScrollView {
                        Text(translatedPreview)
                            .font(.system(size: 14)).foregroundColor(keyTextColor)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(8).background(keyBgColor).cornerRadius(8)
                    HStack {
                        Button("Chèn vào ô chat") {
                            textDocumentProxy.insertText(translatedPreview)
                            translatedPreview = ""; onClose()
                        }.font(.system(size: 12, weight: .bold)).foregroundColor(.blue)
                        Spacer()
                        Button("Xóa kết quả") { translatedPreview = "" }
                            .font(.system(size: 12)).foregroundColor(.gray)
                    }
                }.padding(.horizontal, 8).frame(height: 115)
            } else {
                ScrollView {
                    VStack(spacing: 5) {
                        ForEach(jpTemplates, id: \.self) { tpl in
                            Button(action: {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                textDocumentProxy.insertText(tpl); onClose()
                            }) {
                                Text(tpl).font(.system(size: 13)).foregroundColor(keyTextColor)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(8).background(keyBgColor).cornerRadius(7)
                            }
                        }
                    }.padding(.horizontal, 8)
                }.frame(height: 115)
            }
        }
    }
    private    private func translateInputToJapanese() {
        let source = textDocumentProxy.documentContextBeforeInput ?? ""
        let trimmed = source.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            translatedPreview = "Hãy gõ nội dung vào ô chat trước khi dịch!"
            return
        }
        requestTranslate(text: trimmed, from: "vi", to: "ja") { result in
            while let b = textDocumentProxy.documentContextBeforeInput, !b.isEmpty {
                textDocumentProxy.deleteBackward()
            }
            textDocumentProxy.insertText(result)
            onClose()
        }
    }
    
    private func translateClipboardToVietnamese() {
        guard let clip = UIPasteboard.general.string, !clip.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            translatedPreview = "Bộ nhớ tạm đang trống!"
            return
        }
        requestTranslate(text: clip, from: "ja", to: "vi") { result in
            translatedPreview = result
        }
    }
    
    private func transformCurrentInput(fullWidth: Bool) {
        let source = textDocumentProxy.documentContextBeforeInput ?? ""
        guard !source.isEmpty else { return }
        let converted = fullWidth ? JapaneseEngine.toFullWidth(source) : JapaneseEngine.toHalfWidth(source)
        while let b = textDocumentProxy.documentContextBeforeInput, !b.isEmpty {
            textDocumentProxy.deleteBackward()
        }
        textDocumentProxy.insertText(converted)
    }
    
    private func requestTranslate(text: String, from: String, to: String, completion: @escaping (String) -> Void) {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "clients5." + "google.com"
        components.path = "/translate_a/t"
        components.queryItems = [
            URLQueryItem(name: "client", value: "dict-chrome-ex"),
            URLQueryItem(name: "sl", value: from),
            URLQueryItem(name: "tl", value: to),
            URLQueryItem(name: "q", value: text)
        ]
        guard let url = components.url else { return }
        isLoading = true
        URLSession.shared.dataTask(with: url) { data, _, error in
            DispatchQueue.main.async {
                isLoading = false
                if let error = error {
                    translatedPreview = "Lỗi mạng: \(error.localizedDescription)"
                    return
                }
                guard let data = data else { return }
                if let arr = try? JSONSerialization.jsonObject(with: data) as? [Any] {
                    if let firstStr = arr.first as? String, !firstStr.isEmpty {
                        completion(firstStr)
                        return
                    }
                    if let firstArr = arr.first as? [Any], let firstStr = firstArr.first as? String, !firstStr.isEmpty {
                        completion(firstStr)
                        return
                    }
                }
                if let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let sentences = dict["sentences"] as? [[String: Any]] {
                    let combined = sentences.compactMap { $0["trans"] as? String }.joined()
                    if !combined.isEmpty {
                        completion(combined)
                        return
                    }
                }
                let raw = String(data: data, encoding: .utf8) ?? ""
                translatedPreview = "Phản hồi lạ: \(raw.prefix(60))"
            }
        }.resume()
    }
}
