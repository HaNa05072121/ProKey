import SwiftUI
import UIKit

enum InputLanguageMode {
    case vietnamese
    case hiragana
    case katakana
}

enum ActivePanel {
    case none
    case emoji
    case clipboard
    case snippets
    case translator
}

enum ShiftState {
    case off
    case on
    case capsLock
}

struct KeyboardView: View {
    let textDocumentProxy: UITextDocumentProxy
    let needsInputModeSwitchKey: Bool
    let advanceToNextInputMode: () -> Void
    
    @Environment(\.colorScheme) var colorScheme
    
    @State private var shiftState: ShiftState = .off
    @State private var lastShiftTapTime: Date = .distantPast
    @State private var isSymbols: Bool = false
    @State private var isMoreSymbols: Bool = false
    @State private var langMode: InputLanguageMode = .vietnamese
    @State private var activePanel: ActivePanel = .none
    
    @State private var romajiBuffer: String = ""
    @State private var kanjiCandidates: Array<String> = Array()
    @State private var lastDragX: CGFloat = 0
    @State private var deleteTimer: Timer?
    
    let numberRow = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
    let row1 = ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"]
    let row2 = ["a", "s", "d", "f", "g", "h", "j", "k", "l"]
    let row3 = ["z", "x", "c", "v", "b", "n", "m"]
    
    let symRow1 = ["-", "/", ":", ";", "(", ")", "$", "&", "@", "\""]
    let symRow2 = [".", ",", "?", "!", "'", "[", "]", "{", "}", "#"]
    let symRow3 = ["%", "^", "*", "+", "=", "_", "\\", "|", "~", "<"]
    
    var bgColor: Color {
        colorScheme == .dark ? Color(UIColor(red: 0.11, green: 0.11, blue: 0.12, alpha: 1.0)) : Color(UIColor(red: 0.82, green: 0.84, blue: 0.86, alpha: 1.0))
    }
    
    var keyBgColor: Color {
        colorScheme == .dark ? Color(UIColor(red: 0.23, green: 0.23, blue: 0.24, alpha: 1.0)) : Color.white
    }
    
    var specialKeyBgColor: Color {
        colorScheme == .dark ? Color(UIColor(red: 0.17, green: 0.17, blue: 0.18, alpha: 1.0)) : Color(UIColor(red: 0.68, green: 0.71, blue: 0.75, alpha: 1.0))
    }
    
    var keyTextColor: Color {
        colorScheme == .dark ? Color.white : Color.black
    }
    var body: some View {
        VStack(spacing: 6) {
            proToolbar
            
            if (langMode == .hiragana || langMode == .katakana) && activePanel == .none {
                kanjiSuggestionBar
            }
            
            if activePanel == .emoji {
                EmojiPanelView(
                    onSelect: { emoji in
                        commitRomajiBufferIfNeeded()
                        textDocumentProxy.insertText(emoji)
                    },
                    onBackspace: { handleBackspace() },
                    onClose: { activePanel = .none }
                )
            } else if activePanel == .clipboard {
                ClipboardPanelView(
                    onSelect: { item in
                        commitRomajiBufferIfNeeded()
                        textDocumentProxy.insertText(item)
                        activePanel = .none
                    },
                    onClose: { activePanel = .none }
                )
            } else if activePanel == .snippets {
                SnippetsPanelView(
                    onSelect: { item in
                        commitRomajiBufferIfNeeded()
                        textDocumentProxy.insertText(item)
                        activePanel = .none
                    },
                    onClose: { activePanel = .none }
                )
            } else if activePanel == .translator {
                JapanTranslatorPanel(
                    textDocumentProxy: textDocumentProxy,
                    keyBgColor: keyBgColor,
                    specialKeyBgColor: specialKeyBgColor,
                    keyTextColor: keyTextColor,
                    onClose: { activePanel = .none }
                )
            } else {
                mainKeyboardRows
            }
        }
        .padding(.horizontal, 4)
        .padding(.top, 5)
        .padding(.bottom, 4)
        .background(bgColor)
        .onAppear {
            ClipboardManager.shared.checkAndSaveClipboard()
        }
    }
    
    var kanjiSuggestionBar: some View {
        HStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 2) {
                    if kanjiCandidates.isEmpty {
                        Text(romajiBuffer.isEmpty ? "Gõ Hiragana để gợi ý Kanji..." : romajiBuffer)
                            .font(.system(size: 15))
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 12)
                    } else {
                        ForEach(kanjiCandidates, id: \.self) { candidate in
                            Button(action: {
                                applyKanjiCandidate(candidate)
                            }) {
                                Text(candidate)
                                    .font(.system(size: 18, weight: .regular))
                                    .foregroundColor(keyTextColor)
                                    .padding(.horizontal, 14)
                                    .frame(height: 34)
                            }
                            Divider()
                                .frame(height: 20)
                        }
                    }
                }
            }
            
            if !kanjiCandidates.isEmpty {
                Button(action: {
                    kanjiCandidates.removeAll()
                }) {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(keyTextColor)
                        .frame(width: 36, height: 34)
                }
            }
        }
        .frame(height: 36)
        .background(keyBgColor.opacity(0.85))
        .cornerRadius(6)
    }
    var proToolbar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                Button(action: {
                    commitRomajiBufferIfNeeded()
                    kanjiCandidates.removeAll()
                    switch langMode {
                    case .vietnamese: langMode = .hiragana
                    case .hiragana: langMode = .katakana
                    case .katakana: langMode = .vietnamese
                    }
                }) {
                    Text(langModeLabel)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(langModeColor)
                        .cornerRadius(6)
                }
                
                toolbarButton(icon: "character.book.closed", title: "Dịch JP", isActive: activePanel == .translator) {
                    togglePanel(.translator)
                }
                
                toolbarButton(icon: "doc.on.clipboard", title: "Dán", isActive: false) {
                    commitRomajiBufferIfNeeded()
                    if let str = UIPasteboard.general.string {
                        ClipboardManager.shared.addItem(str)
                        textDocumentProxy.insertText(str)
                    }
                }
                
                toolbarButton(icon: "list.clipboard", title: "Lịch sử", isActive: activePanel == .clipboard) {
                    ClipboardManager.shared.checkAndSaveClipboard()
                    togglePanel(.clipboard)
                }
                
                toolbarButton(icon: "bolt.fill", title: "Mẫu", isActive: activePanel == .snippets) {
                    togglePanel(.snippets)
                }
                
                Text("@")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(keyTextColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(specialKeyBgColor)
                    .cornerRadius(6)
                    .onTapGesture {
                        commitRomajiBufferIfNeeded()
                        textDocumentProxy.insertText("@")
                    }
                    .onLongPressGesture {
                        commitRomajiBufferIfNeeded()
                        textDocumentProxy.insertText("@gmail.com")
                    }
                
                Button(action: {
                    commitRomajiBufferIfNeeded()
                    kanjiCandidates.removeAll()
                    while let before = textDocumentProxy.documentContextBeforeInput, !before.isEmpty {
                        textDocumentProxy.deleteBackward()
                    }
                }) {
                    Image(systemName: "trash")
                        .font(.system(size: 13))
                        .foregroundColor(.red)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(specialKeyBgColor)
                        .cornerRadius(6)
                }
            }
            .padding(.horizontal, 2)
        }
        .frame(height: 30)
    }
    
    var langModeLabel: String {
        switch langMode {
        case .vietnamese: return "VN"
        case .hiragana: return "あ"
        case .katakana: return "ア"
        }
    }
    
    var langModeColor: Color {
        switch langMode {
        case .vietnamese: return Color.blue
        case .hiragana: return Color.orange
        case .katakana: return Color.purple
        }
    }
    
    func toolbarButton(icon: String, title: String, isActive: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 12))
                Text(title)
                    .font(.system(size: 12, weight: .medium))
            }
            .foregroundColor(isActive ? .white : keyTextColor)
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(isActive ? Color.blue : specialKeyBgColor)
            .cornerRadius(6)
        }
    }
    
    func togglePanel(_ panel: ActivePanel) {
        if activePanel == panel {
            activePanel = .none
        } else {
            activePanel = panel
        }
    }
    var mainKeyboardRows: some View {
        VStack(spacing: 7) {
            HStack(spacing: 5) {
                ForEach(numberRow, id: \.self) { num in
                    keyButton(label: num, height: 36) {
                        commitRomajiBufferIfNeeded()
                        kanjiCandidates.removeAll()
                        textDocumentProxy.insertText(num)
                    }
                }
            }
            
            if !isSymbols {
                HStack(spacing: 5) {
                    ForEach(row1, id: \.self) { char in
                        let display = (shiftState != .off) ? char.uppercased() : char
                        keyButton(label: display, height: 44) {
                            handleCharacterInput(display)
                        }
                    }
                }
                
                HStack(spacing: 5) {
                    ForEach(row2, id: \.self) { char in
                        let display = (shiftState != .off) ? char.uppercased() : char
                        keyButton(label: display, height: 44) {
                            handleCharacterInput(display)
                        }
                    }
                }
                .padding(.horizontal, 16)
                
                HStack(spacing: 5) {
                    Button(action: {
                        handleShiftTap()
                    }) {
                        Image(systemName: shiftIconName)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(shiftState != .off ? .black : keyTextColor)
                            .frame(width: 42, height: 44)
                            .background(shiftState != .off ? Color.white : specialKeyBgColor)
                            .cornerRadius(6)
                            .shadow(color: Color.black.opacity(0.25), radius: 0.5, x: 0, y: 1)
                    }
                    
                    ForEach(row3, id: \.self) { char in
                        let display = (shiftState != .off) ? char.uppercased() : char
                        keyButton(label: display, height: 44) {
                            handleCharacterInput(display)
                        }
                    }
                    
                    backspaceButton
                }
            } else {
                let currentSym1 = isMoreSymbols ? symRow3 : symRow1
                let currentSym2 = symRow2
                
                HStack(spacing: 5) {
                    ForEach(currentSym1, id: \.self) { sym in
                        keyButton(label: sym, height: 44) {
                            commitRomajiBufferIfNeeded()
                            textDocumentProxy.insertText(sym)
                        }
                    }
                }
                
                HStack(spacing: 5) {
                    ForEach(currentSym2, id: \.self) { sym in
                        keyButton(label: sym, height: 44) {
                            commitRomajiBufferIfNeeded()
                            textDocumentProxy.insertText(sym)
                        }
                    }
                }
                
                HStack(spacing: 5) {
                    Button(action: {
                        isMoreSymbols.toggle()
                    }) {
                        Text(isMoreSymbols ? "123" : "#+=")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(keyTextColor)
                            .frame(width: 44, height: 44)
                            .background(specialKeyBgColor)
                            .cornerRadius(6)
                    }
                    
                    ForEach(["(", ")", "!", "?", "'", "\""], id: \.self) { sym in
                        keyButton(label: sym, height: 44) {
                            commitRomajiBufferIfNeeded()
                            textDocumentProxy.insertText(sym)
                        }
                    }
                    
                    backspaceButton
                }
            }
            HStack(spacing: 5) {
                Button(action: {
                    commitRomajiBufferIfNeeded()
                    isSymbols.toggle()
                    isMoreSymbols = false
                }) {
                    Text(isSymbols ? "ABC" : "123")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(keyTextColor)
                        .frame(width: 42, height: 44)
                        .background(specialKeyBgColor)
                        .cornerRadius(6)
                }
                
                Button(action: {
                    commitRomajiBufferIfNeeded()
                    activePanel = .emoji
                }) {
                    Image(systemName: "face.smiling")
                        .font(.system(size: 18))
                        .foregroundColor(keyTextColor)
                        .frame(width: 36, height: 44)
                        .background(specialKeyBgColor)
                        .cornerRadius(6)
                }
                
                Button(action: {
                    commitRomajiBufferIfNeeded()
                    kanjiCandidates.removeAll()
                    textDocumentProxy.insertText(".")
                }) {
                    Text(".")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(keyTextColor)
                        .frame(width: 32, height: 44)
                        .background(specialKeyBgColor)
                        .cornerRadius(6)
                }
                
                Text(spaceButtonTitle)
                    .font(.system(size: 15))
                    .foregroundColor(keyTextColor)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(keyBgColor)
                    .cornerRadius(6)
                    .shadow(color: Color.black.opacity(0.25), radius: 0.5, x: 0, y: 1)
                    .onTapGesture {
                        if !kanjiCandidates.isEmpty, let firstKanji = kanjiCandidates.first {
                            applyKanjiCandidate(firstKanji)
                        } else {
                            commitRomajiBufferIfNeeded()
                            kanjiCandidates.removeAll()
                            textDocumentProxy.insertText(" ")
                        }
                    }
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                let delta = value.translation.width - lastDragX
                                if abs(delta) > 8 {
                                    let offset = delta > 0 ? 1 : -1
                                    textDocumentProxy.adjustTextPosition(byCharacterOffset: offset)
                                    lastDragX = value.translation.width
                                }
                            }
                            .onEnded { _ in
                                lastDragX = 0
                            }
                    )
                
                Button(action: {
                    commitRomajiBufferIfNeeded()
                    kanjiCandidates.removeAll()
                    textDocumentProxy.insertText(".com")
                }) {
                    Text(".com")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(keyTextColor)
                        .frame(width: 44, height: 44)
                        .background(specialKeyBgColor)
                        .cornerRadius(6)
                }
                
                Button(action: {
                    commitRomajiBufferIfNeeded()
                    kanjiCandidates.removeAll()
                    textDocumentProxy.insertText("\n")
                }) {
                    Text("Nhập")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 62, height: 44)
                        .background(Color.blue)
                        .cornerRadius(6)
                }
            }
        }
    }
    var spaceButtonTitle: String {
        if !romajiBuffer.isEmpty {
            return romajiBuffer
        }
        if !kanjiCandidates.isEmpty {
            return "変換"
        }
        return "khoảng cách"
    }
    
    var shiftIconName: String {
        switch shiftState {
        case .off: return "shift"
        case .on: return "shift.fill"
        case .capsLock: return "capslock.fill"
        }
    }
    
    func handleShiftTap() {
        let now = Date()
        let interval = now.timeIntervalSince(lastShiftTapTime)
        lastShiftTapTime = now
        
        if shiftState == .capsLock {
            shiftState = .off
        } else if shiftState == .on && interval < 0.35 {
            shiftState = .capsLock
        } else if shiftState == .on {
            shiftState = .off
        } else {
            shiftState = .on
        }
    }
    
    func keyButton(label: String, height: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 20, weight: .regular))
                .foregroundColor(keyTextColor)
                .frame(maxWidth: .infinity)
                .frame(height: height)
                .background(keyBgColor)
                .cornerRadius(6)
                .shadow(color: Color.black.opacity(0.25), radius: 0.5, x: 0, y: 1)
        }
    }
    
    var backspaceButton: some View {
        Image(systemName: "delete.left")
            .font(.system(size: 17))
            .foregroundColor(keyTextColor)
            .frame(width: 42, height: 44)
            .background(specialKeyBgColor)
            .cornerRadius(6)
            .onTapGesture {
                handleBackspace()
            }
            .onLongPressGesture(minimumDuration: 0.3, pressing: { isPressing in
                if isPressing {
                    deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { _ in
                        handleBackspace()
                    }
                } else {
                    deleteTimer?.invalidate()
                    deleteTimer = nil
                }
            }, perform: {})
    }
    
    func handleCharacterInput(_ charStr: String) {
        guard let ch = charStr.first else { return }
        
        if langMode == .vietnamese {
            let before = textDocumentProxy.documentContextBeforeInput ?? ""
            let parts = before.components(separatedBy: .whitespacesAndNewlines)
            let currentWord = parts.last ?? ""
            
            let processed = VietnameseTelex.process(currentWord: currentWord, inputChar: ch)
            
            for _ in 0..<currentWord.count {
                textDocumentProxy.deleteBackward()
            }
            textDocumentProxy.insertText(processed)
        } else {
            let mode: JapaneseEngine.Mode = (langMode == .hiragana) ? .hiragana : .katakana
            let res = JapaneseEngine.processRomaji(buffer: romajiBuffer, newChar: ch, mode: mode)
            romajiBuffer = res.remainingBuffer
            if !res.output.isEmpty {
                textDocumentProxy.insertText(res.output)
                updateKanjiSuggestions()
            }
        }
        
        if shiftState == .on {
            shiftState = .off
        }
    }
    
    func handleBackspace() {
        if !romajiBuffer.isEmpty {
            romajiBuffer.removeLast()
        } else {
            textDocumentProxy.deleteBackward()
            if langMode == .hiragana || langMode == .katakana {
                updateKanjiSuggestions()
            }
        }
    }
    
    func commitRomajiBufferIfNeeded() {
        if !romajiBuffer.isEmpty {
            textDocumentProxy.insertText(romajiBuffer)
            romajiBuffer = ""
        }
    }
    
    func extractActiveJapanesePhrase() -> String {
        guard let before = textDocumentProxy.documentContextBeforeInput, !before.isEmpty else {
            return ""
        }
        var result: Array<Character> = Array()
        for ch in before.reversed() {
            if let scalar = ch.unicodeScalars.first {
                let val = scalar.value
                if (val >= 0x3040 && val <= 0x309F) || (val >= 0x30A0 && val <= 0x30FF) {
                    result.insert(ch, at: 0)
                } else {
                    break
                }
            } else {
                break
            }
        }
        return String(result)
    }
    
    func updateKanjiSuggestions() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
            let phrase = self.extractActiveJapanesePhrase()
            guard !phrase.isEmpty else {
                self.kanjiCandidates.removeAll()
                return
            }
            JapaneseEngine.fetchKanjiCandidates(for: phrase) { candidates in
                self.kanjiCandidates = candidates
            }
        }
    }
    
    func applyKanjiCandidate(_ kanji: String) {
        commitRomajiBufferIfNeeded()
        let phrase = extractActiveJapanesePhrase()
        for _ in 0..<phrase.count {
            textDocumentProxy.deleteBackward()
        }
        textDocumentProxy.insertText(kanji)
        kanjiCandidates.removeAll()
    }
}
