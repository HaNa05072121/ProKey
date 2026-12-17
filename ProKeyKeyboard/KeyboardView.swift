import SwiftUI
import UIKit

enum KeyboardMode { case letters, numbers, symbols, emoji }
enum ProPanel { case none, clipboard, snippets, japan }

struct KeyboardView: View {
    var textDocumentProxy: UITextDocumentProxy
    @Environment(\.colorScheme) var colorScheme
    
    @State private var mode: KeyboardMode = .letters
    @State private var activePanel: ProPanel = .none
    @State private var langMode: InputLangMode = .vn
    @State private var romajiBuffer: String = ""
    
    @State private var shiftState: Int = 1
    @State private var pressedKey: String? = nil
    @State private var deleteTimer: Timer?
    @State private var isDeleting: Bool = false
    @State private var lastSpaceTime: Date = .distantPast
    @State private var lastDragX: CGFloat = 0
    @State private var statusBanner: String? = nil
    
    @State private var clipboardHistory: [String] = []
    @State private var snippets: [String] = [
        "Ok bạn nhé 👍", "Đợi mình một chút nhé!", "Cho mình xin số tài khoản với", "Cảm ơn bạn nhiều nha ❤️"
    ]
    
    private let numRow1 = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
    private let row1 = ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"]
    private let row2 = ["a", "s", "d", "f", "g", "h", "j", "k", "l"]
    private let row3 = ["z", "x", "c", "v", "b", "n", "m"]
    private let numRow2 = ["-", "/", ":", ";", "(", ")", "¥", "&", "@", "\""]
    private let numRow3 = [".", ",", "?", "!", "'"]
    private let symRow1 = ["[", "]", "{", "}", "#", "%", "^", "*", "+", "="]
    private let symRow2 = ["_", "\\", "|", "~", "<", ">", "「", "」", "・", "。"]
    private let symRow3 = [".", ",", "?", "!", "'"]
    
    private var bgColor: Color { colorScheme == .dark ? Color(red: 0.11, green: 0.11, blue: 0.12) : Color(red: 0.82, green: 0.84, blue: 0.86) }
    private var keyBgColor: Color { colorScheme == .dark ? Color(red: 0.26, green: 0.26, blue: 0.28) : .white }
    private var specialKeyBgColor: Color { colorScheme == .dark ? Color(red: 0.18, green: 0.18, blue: 0.20) : Color(red: 0.68, green: 0.71, blue: 0.75) }
    private var keyTextColor: Color { colorScheme == .dark ? .white : .black }
    
    var body: some View {
        VStack(spacing: 6) {
            proToolbar
            if activePanel == .clipboard {
                ClipboardListPanel(history: clipboardHistory, keyBgColor: keyBgColor, keyTextColor: keyTextColor,
                                   onSelect: { textDocumentProxy.insertText($0); activePanel = .none },
                                   onClose: { activePanel = .none })
            } else if activePanel == .snippets {
                SnippetsListPanel(snippets: $snippets, keyBgColor: keyBgColor, keyTextColor: keyTextColor,
                                  onSelect: { textDocumentProxy.insertText($0); activePanel = .none },
                                  onSave: { UserDefaults.standard.set(snippets, forKey: "ProKey_Snippets"); showStatus("Đã cập nhật!") },
                                  onClose: { activePanel = .none })
            } else if activePanel == .japan {
                JapanTranslatorPanel(textDocumentProxy: textDocumentProxy, keyBgColor: keyBgColor,
                                     specialKeyBgColor: specialKeyBgColor, keyTextColor: keyTextColor,
                                     onClose: { activePanel = .none })
            } else if mode == .emoji {
                EmojiPickerPanel(textDocumentProxy: textDocumentProxy, specialKeyBgColor: specialKeyBgColor,
                                 keyTextColor: keyTextColor, onClose: { mode = .letters })
            } else {
                VStack(spacing: 7) {
                    if mode == .letters { lettersLayout } else { symbolsLayout }
                    bottomControlRow
                }
            }
        }
        .padding(.vertical, 6).background(bgColor)
        .onAppear {
            captureClipboard()
            if let saved = UserDefaults.standard.stringArray(forKey: "ProKey_Snippets"), !saved.isEmpty { snippets = saved }
        }
    }
    private var proToolbar: some View {
        HStack(spacing: 4) {
            // Nút chuyển nhanh VN -> あ (Hiragana) -> ア (Katakana)
            Button(action: {
                haptic(.medium); romajiBuffer = ""
                if langMode == .vn { langMode = .hiragana; shiftState = 0; showStatus("Gõ Hiragana") }
                else if langMode == .hiragana { langMode = .katakana; shiftState = 0; showStatus("Gõ Katakana") }
                else { langMode = .vn; shiftState = 1; showStatus("Tiếng Việt Telex") }
            }) {
                Text(langMode.rawValue).font(.system(size: 12, weight: .heavy))
                    .frame(width: 32, height: 26)
                    .background(langMode == .vn ? Color.blue : Color.orange)
                    .foregroundColor(.white).cornerRadius(6)
            }
            
            // Nút Dịch & Tiện ích Nhật
            chipBtn(icon: "character.book.closed", title: "Dịch JP", active: activePanel == .japan) {
                activePanel = (activePanel == .japan) ? .none : .japan
            }
            chipBtn(icon: "doc.on.clipboard", title: "Dán", active: false) {
                captureClipboard()
                if let str = UIPasteboard.general.string, !str.isEmpty { textDocumentProxy.insertText(str); showStatus("Đã dán!") }
            }
            chipBtn(icon: "list.bullet.clipboard", title: "Lịch sử", active: activePanel == .clipboard) {
                captureClipboard(); activePanel = (activePanel == .clipboard) ? .none : .clipboard
            }
            chipBtn(icon: "bolt.fill", title: "Mẫu", active: activePanel == .snippets) {
                activePanel = (activePanel == .snippets) ? .none : .snippets
            }
            Text("@").font(.system(size: 13, weight: .bold))
                .padding(.horizontal, 7).padding(.vertical, 5)
                .background(specialKeyBgColor.opacity(0.8)).foregroundColor(keyTextColor).cornerRadius(6)
                .onTapGesture { haptic(); textDocumentProxy.insertText("@") }
                .onLongPressGesture(minimumDuration: 0.35) { haptic(.medium); textDocumentProxy.insertText("@gmail.com") }
            Spacer()
            Button(action: {
                haptic(.medium); romajiBuffer = ""
                while let b = textDocumentProxy.documentContextBeforeInput, !b.isEmpty { textDocumentProxy.deleteBackward() }
                shiftState = (langMode == .vn) ? 1 : 0; showStatus("Đã xóa")
            }) {
                Image(systemName: "trash").font(.system(size: 12, weight: .semibold))
                    .frame(width: 26, height: 26).background(Color.red.opacity(0.2)).foregroundColor(.red).cornerRadius(6)
            }
        }.padding(.horizontal, 4)
    }
    
    private func chipBtn(icon: String, title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: { haptic(); action() }) {
            HStack(spacing: 2) {
                Image(systemName: icon).font(.system(size: 10))
                Text(title).font(.system(size: 11, weight: .semibold))
            }
            .padding(.horizontal, 6).padding(.vertical, 5)
            .background(active ? Color.blue : specialKeyBgColor.opacity(0.8))
            .foregroundColor(active ? .white : keyTextColor).cornerRadius(6)
        }
    }
    
    private var lettersLayout: some View {
        VStack(spacing: 7) {
            HStack(spacing: 4) {
                ForEach(numRow1, id: \.self) { num in
                    Button(action: { haptic(); romajiBuffer = ""; textDocumentProxy.insertText(num) }) {
                        Text(num).font(.system(size: 19, weight: .medium))
                            .frame(maxWidth: .infinity).frame(height: 40)
                            .background(keyBgColor).foregroundColor(keyTextColor).cornerRadius(6)
                    }
                }
            }.padding(.horizontal, 3)
            HStack(spacing: 4) { ForEach(row1, id: \.self) { c in letterBtn(c) } }.padding(.horizontal, 3)
            HStack(spacing: 4) { ForEach(row2, id: \.self) { c in letterBtn(c) } }.padding(.horizontal, 14)
            HStack(spacing: 4) {
                Button(action: { haptic(); shiftState = (shiftState == 0) ? 1 : 0 }) {
                    Image(systemName: shiftState == 2 ? "capslock.fill" : (shiftState == 1 ? "shift.fill" : "shift"))
                        .font(.system(size: 17, weight: .medium)).frame(width: 44, height: 46)
                        .background(shiftState > 0 ? Color.white : specialKeyBgColor)
                        .foregroundColor(shiftState > 0 ? .black : keyTextColor).cornerRadius(6)
                }.simultaneousGesture(TapGesture(count: 2).onEnded { shiftState = 2 })
                ForEach(row3, id: \.self) { c in letterBtn(c) }
                backspaceBtn
            }.padding(.horizontal, 3)
        }
    }
    private var symbolsLayout: some View {
        let r1 = mode == .numbers ? numRow1 : symRow1
        let r2 = mode == .numbers ? numRow2 : symRow2
        let r3 = mode == .numbers ? numRow3 : symRow3
        return VStack(spacing: 7) {
            HStack(spacing: 4) { ForEach(r1, id: \.self) { symBtn($0) } }.padding(.horizontal, 3)
            HStack(spacing: 4) { ForEach(r2, id: \.self) { symBtn($0) } }.padding(.horizontal, 3)
            HStack(spacing: 4) {
                Button(action: { haptic(); mode = (mode == .numbers) ? .symbols : .numbers }) {
                    Text(mode == .numbers ? "#+=" : "123").font(.system(size: 14, weight: .semibold))
                        .frame(width: 44, height: 46).background(specialKeyBgColor).foregroundColor(keyTextColor).cornerRadius(6)
                }
                ForEach(r3, id: \.self) { symBtn($0) }
                backspaceBtn
            }.padding(.horizontal, 3)
        }
    }
    
    private var bottomControlRow: some View {
        HStack(spacing: 4) {
            Button(action: { haptic(); mode = (mode == .letters) ? .numbers : .letters }) {
                Text(mode == .letters ? "123" : "ABC").font(.system(size: 14, weight: .semibold))
                    .frame(width: 42, height: 44).background(specialKeyBgColor).foregroundColor(keyTextColor).cornerRadius(6)
            }
            Button(action: { haptic(); mode = .emoji }) {
                Image(systemName: "face.smiling").font(.system(size: 18))
                    .frame(width: 38, height: 44).background(specialKeyBgColor).foregroundColor(keyTextColor).cornerRadius(6)
            }
            Button(action: { haptic(); romajiBuffer = ""; textDocumentProxy.insertText("."); if langMode == .vn { shiftState = 1 } }) {
                Text(".").font(.system(size: 22, weight: .bold))
                    .frame(width: 34, height: 44).background(specialKeyBgColor).foregroundColor(keyTextColor).cornerRadius(6)
            }
            Button(action: { haptic(); romajiBuffer = ""; textDocumentProxy.insertText(".com") }) {
                Text(".com").font(.system(size: 13, weight: .semibold))
                    .frame(width: 46, height: 44).background(specialKeyBgColor).foregroundColor(keyTextColor).cornerRadius(6)
            }
            Text("khoảng cách").font(.system(size: 14)).frame(maxWidth: .infinity).frame(height: 44)
                .background(keyBgColor).foregroundColor(keyTextColor).cornerRadius(6)
                .onTapGesture { haptic(); handleSpace() }
                .gesture(DragGesture(minimumDistance: 8).onChanged { v in
                    let delta = v.translation.width - lastDragX
                    if abs(delta) >= 10 {
                        textDocumentProxy.adjustTextPosition(byCharacterOffset: delta > 0 ? 1 : -1)
                        lastDragX = v.translation.width
                    }
                }.onEnded { _ in lastDragX = 0 })
            Button(action: { haptic(.medium); romajiBuffer = ""; textDocumentProxy.insertText("\n"); if langMode == .vn { shiftState = 1 } }) {
                Text(returnLabel).font(.system(size: 15, weight: .semibold))
                    .frame(width: 66, height: 44).background(Color.blue).foregroundColor(.white).cornerRadius(6)
            }
        }.padding(.horizontal, 3)
    }
    
    private func letterBtn(_ char: String) -> some View {
        let disp = (shiftState > 0 && langMode == .vn) ? char.uppercased() : char
        let active = pressedKey == disp
        return Text(disp).font(.system(size: 22)).frame(maxWidth: .infinity).frame(height: 46)
            .background(active ? Color.blue.opacity(0.35) : keyBgColor).foregroundColor(keyTextColor).cornerRadius(6)
            .overlay(Group {
                if active {
                    Text(disp).font(.system(size: 28, weight: .bold)).frame(width: 48, height: 54)
                        .background(keyBgColor).foregroundColor(keyTextColor).cornerRadius(8).shadow(radius: 4).offset(y: -50)
                }
            })
            .onTapGesture {
                haptic(); pressedKey = disp
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.09) { if pressedKey == disp { pressedKey = nil } }
                handleLetter(disp)
            }
    }
    
    private func symBtn(_ char: String) -> some View {
        Button(action: { haptic(); romajiBuffer = ""; textDocumentProxy.insertText(char); if [".", "!", "?"].contains(char) && langMode == .vn { shiftState = 1 } }) {
            Text(char).font(.system(size: 21)).frame(maxWidth: .infinity).frame(height: 46)
                .background(keyBgColor).foregroundColor(keyTextColor).cornerRadius(6)
        }
    }
    
    private var backspaceBtn: some View {
        Image(systemName: "delete.left").font(.system(size: 18)).frame(width: 44, height: 46)
            .background(specialKeyBgColor).foregroundColor(keyTextColor).cornerRadius(6)
            .gesture(DragGesture(minimumDistance: 0).onChanged { _ in
                guard !isDeleting else { return }
                isDeleting = true; haptic(); deleteChar()
                deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.35, repeats: false) { _ in
                    deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.07, repeats: true) { _ in deleteChar() }
                }
            }.onEnded { _ in isDeleting = false; deleteTimer?.invalidate(); deleteTimer = nil })
    }
    
    private func handleLetter(_ input: String) {
        if langMode == .vn {
            let ctx = textDocumentProxy.documentContextBeforeInput ?? ""
            let word = ctx.components(separatedBy: CharacterSet.whitespacesAndNewlines).last ?? ""
            if word.isEmpty { textDocumentProxy.insertText(input) }
            else {
                let res = VietnameseTelex.process(word: word, input: input)
                if res.replaced {
                    for _ in 0..<word.count { textDocumentProxy.deleteBackward() }
                    textDocumentProxy.insertText(res.newWord)
                } else { textDocumentProxy.insertText(input) }
            }
            if shiftState == 1 { shiftState = 0 }
        } else {
            let oldLen = romajiBuffer.count
            romajiBuffer += input.lowercased()
            let converted = JapaneseEngine.process(buffer: romajiBuffer, toKatakana: langMode == .katakana)
            for _ in 0..<oldLen { textDocumentProxy.deleteBackward() }
            textDocumentProxy.insertText(converted)
            romajiBuffer = converted
        }
    }
    
    private func handleSpace() {
        romajiBuffer = ""
        let now = Date(); let ctx = textDocumentProxy.documentContextBeforeInput ?? ""
        if langMode == .vn && now.timeIntervalSince(lastSpaceTime) < 0.35, ctx.hasSuffix(" "), !ctx.hasSuffix("  ") {
            textDocumentProxy.deleteBackward(); textDocumentProxy.insertText(". "); shiftState = 1
        } else {
            textDocumentProxy.insertText(" ")
            if langMode == .vn && (ctx.hasSuffix(".") || ctx.hasSuffix("!") || ctx.hasSuffix("?")) { shiftState = 1 }
        }
        lastSpaceTime = now
    }
    
    private func deleteChar() {
        if !romajiBuffer.isEmpty { romajiBuffer.removeLast() }
        textDocumentProxy.deleteBackward()
        if (textDocumentProxy.documentContextBeforeInput ?? "").isEmpty && langMode == .vn { shiftState = 1 }
    }
    
    private func captureClipboard() {
        if let str = UIPasteboard.general.string, !str.isEmpty {
            clipboardHistory.removeAll { $0 == str }; clipboardHistory.insert(str, at: 0)
            if clipboardHistory.count > 12 { clipboardHistory = Array(clipboardHistory.prefix(12)) }
        }
    }
    
    private func showStatus(_ msg: String) {
        withAnimation { statusBanner = msg }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) { withAnimation { statusBanner = nil } }
    }
    
    private var returnLabel: String {
        switch textDocumentProxy.returnKeyType {
        case .send: return "Gửi"; case .search: return "Tìm"; case .go: return "Đi"
        case .done: return "Xong"; case .next: return "Tiếp"; default: return "Nhập"
        }
    }
    
    private func haptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
}
