import SwiftUI
import UIKit

struct EmojiPickerPanel: View {
    var textDocumentProxy: UITextDocumentProxy
    var specialKeyBgColor: Color
    var keyTextColor: Color
    var onClose: () -> Void
    
    @State private var selectedTab: String = "recents"
    @State private var recentEmojis: [String] = EmojiManager.getRecents()
    
    var body: some View {
        let currentEmojis: [String] = {
            if selectedTab == "recents" { return recentEmojis }
            return EmojiManager.categories.first(where: { $0.id == selectedTab })?.emojis ?? []
        }()
        
        VStack(spacing: 6) {
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHGrid(rows: Array(repeating: GridItem(.fixed(38), spacing: 4), count: 4), spacing: 6) {
                    ForEach(currentEmojis, id: \.self) { emoji in
                        Button(action: {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            textDocumentProxy.insertText(emoji)
                            EmojiManager.addRecent(emoji)
                            recentEmojis = EmojiManager.getRecents()
                        }) {
                            Text(emoji).font(.system(size: 28)).frame(width: 38, height: 38)
                        }
                    }
                }
                .padding(.horizontal, 8)
            }
            .frame(height: 168)
            
            HStack(spacing: 6) {
                Button(action: onClose) {
                    Text("ABC")
                        .font(.system(size: 14, weight: .semibold))
                        .padding(.horizontal, 10)
                        .frame(height: 34)
                        .background(specialKeyBgColor)
                        .foregroundColor(keyTextColor)
                        .cornerRadius(6)
                }
                
                Button(action: { selectedTab = "recents" }) {
                    Image(systemName: "clock")
                        .font(.system(size: 14))
                        .frame(maxWidth: .infinity).frame(height: 34)
                        .background(selectedTab == "recents" ? Color.blue.opacity(0.25) : Color.clear)
                        .foregroundColor(selectedTab == "recents" ? .blue : .gray)
                        .cornerRadius(6)
                }
                
                ForEach(EmojiManager.categories) { cat in
                    Button(action: { selectedTab = cat.id }) {
                        Text(cat.icon)
                            .font(.system(size: 16))
                            .frame(maxWidth: .infinity).frame(height: 34)
                            .background(selectedTab == cat.id ? Color.blue.opacity(0.25) : Color.clear)
                            .cornerRadius(6)
                    }
                }
                
                Button(action: { textDocumentProxy.deleteBackward() }) {
                    Image(systemName: "delete.left")
                        .font(.system(size: 15))
                        .frame(width: 38, height: 34)
                        .background(specialKeyBgColor)
                        .foregroundColor(keyTextColor)
                        .cornerRadius(6)
                }
            }
            .padding(.horizontal, 6)
        }
    }
}

struct ClipboardListPanel: View {
    var history: [String]
    var keyBgColor: Color
    var keyTextColor: Color
    var onSelect: (String) -> Void
    var onClose: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Lịch sử bộ nhớ tạm (Chạm để dán)")
                    .font(.system(size: 12, weight: .bold)).foregroundColor(.gray)
                Spacer()
                Button("Đóng", action: onClose).font(.system(size: 12, weight: .semibold))
            }
            .padding(.horizontal, 8)
            
            ScrollView {
                VStack(spacing: 6) {
                    if history.isEmpty {
                        Text("Chưa có nội dung nào được sao chép.")
                            .font(.system(size: 13)).foregroundColor(.gray).padding(.top, 30)
                    } else {
                        ForEach(history, id: \.self) { item in
                            Button(action: { onSelect(item) }) {
                                HStack {
                                    Text(item).font(.system(size: 14)).lineLimit(2)
                                        .foregroundColor(keyTextColor).multilineTextAlignment(.leading)
                                    Spacer()
                                    Image(systemName: "arrow.up.left.circle").foregroundColor(.blue)
                                }
                                .padding(10).background(keyBgColor).cornerRadius(8)
                            }
                        }
                    }
                }
                .padding(.horizontal, 8)
            }
            .frame(height: 175)
        }
    }
}

struct SnippetsListPanel: View {
    @Binding var snippets: [String]
    var keyBgColor: Color
    var keyTextColor: Color
    var onSelect: (String) -> Void
    var onSave: () -> Void
    var onClose: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Mẫu câu nhanh (Nhấn giữ để xóa)")
                    .font(.system(size: 12, weight: .bold)).foregroundColor(.gray)
                Spacer()
                Button("+ Từ Clipboard") {
                    if let clip = UIPasteboard.general.string, !clip.isEmpty, !snippets.contains(clip) {
                        snippets.insert(clip, at: 0)
                        onSave()
                    }
                }
                .font(.system(size: 12, weight: .semibold))
                Button("Đóng", action: onClose).font(.system(size: 12, weight: .semibold)).padding(.leading, 8)
            }
            .padding(.horizontal, 8)
            
            ScrollView {
                VStack(spacing: 6) {
                    ForEach(snippets, id: \.self) { snip in
                        Text(snip)
                            .font(.system(size: 14)).foregroundColor(keyTextColor)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(10).background(keyBgColor).cornerRadius(8)
                            .onTapGesture { onSelect(snip) }
                            .onLongPressGesture {
                                snippets.removeAll { $0 == snip }
                                onSave()
                            }
                    }
                }
                .padding(.horizontal, 8)
            }
            .frame(height: 175)
        }
    }
}
