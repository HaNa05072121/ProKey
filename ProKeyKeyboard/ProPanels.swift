import SwiftUI
import UIKit

class ClipboardManager: ObservableObject {
    static let shared = ClipboardManager()
    @Published var items: [String] = []
    private let key = "ProKey_ClipboardHistory"
    private var lastChangeCount: Int = -1
    
    init() {
        load()
    }
    
    func load() {
        if let saved = UserDefaults.standard.stringArray(forKey: key) {
            items = saved
        }
    }
    
    func checkAndSaveClipboard() {
        let pb = UIPasteboard.general
        if pb.changeCount != lastChangeCount {
            lastChangeCount = pb.changeCount
            if let str = pb.string, !str.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                addItem(str)
            }
        }
    }
    
    func addItem(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        items.removeAll { $0 == trimmed }
        items.insert(trimmed, at: 0)
        if items.count > 30 {
            items = Array(items.prefix(30))
        }
        UserDefaults.standard.set(items, forKey: key)
    }
    
    func removeItem(at offsets: IndexSet) {
        items.remove(atOffsets: offsets)
        UserDefaults.standard.set(items, forKey: key)
    }
    
    func clearAll() {
        items.removeAll()
        UserDefaults.standard.set(items, forKey: key)
    }
}

class SnippetsManager: ObservableObject {
    static let shared = SnippetsManager()
    @Published var snippets: [String] = []
    private let key = "ProKey_CustomSnippets"
    
    init() {
        if let saved = UserDefaults.standard.stringArray(forKey: key) {
            snippets = saved
        } else {
            snippets = [
                "Cảm ơn bạn đã liên hệ!",
                "Mình sẽ phản hồi lại ngay nhé.",
                "よろしくお願いします。",
                "いつもお世話になっております。"
            ]
        }
    }
    
    func addSnippet(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !snippets.contains(trimmed) else { return }
        snippets.insert(trimmed, at: 0)
        UserDefaults.standard.set(snippets, forKey: key)
    }
    
    func deleteSnippet(_ text: String) {
        snippets.removeAll { $0 == text }
        UserDefaults.standard.set(snippets, forKey: key)
    }
}

struct EmojiPanelView: View {
    let onSelect: (String) -> Void
    let onBackspace: () -> Void
    let onClose: () -> Void
    
    @State private var selectedCategory: Int = 0
    @State private var recentEmojis: [String] = UserDefaults.standard.stringArray(forKey: "ProKey_RecentEmojis") ?? ["😂", "❤️", "👍", "😭", "🙏", "🥰", "🔥", "✨"]
    
    let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 8)
    
    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Button(action: onClose) {
                    Text("ABC")
                        .font(.system(size: 13, weight: .bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(6)
                }
                
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        Button(action: { selectedCategory = -1 }) {
                            Text("🕒")
                                .padding(5)
                                .background(selectedCategory == -1 ? Color.blue.opacity(0.3) : Color.clear)
                                .cornerRadius(6)
                        }
                        ForEach(0..<EmojiData.categories.count, id: \.self) { idx in
                            Button(action: { selectedCategory = idx }) {
                                Text(EmojiData.categories[idx].icon)
                                    .padding(5)
                                    .background(selectedCategory == idx ? Color.blue.opacity(0.3) : Color.clear)
                                    .cornerRadius(6)
                            }
                        }
                    }
                }
                
                Button(action: onBackspace) {
                    Image(systemName: "delete.left")
                        .font(.system(size: 16))
                        .padding(6)
                        .background(Color.gray.opacity(0.25))
                        .cornerRadius(6)
                }
            }
            .padding(.horizontal, 4)
            
            ScrollView {
                LazyVGrid(columns: columns, spacing: 8) {
                    let list = selectedCategory == -1 ? recentEmojis : EmojiData.categories[selectedCategory].emojis
                    ForEach(list, id: \.self) { emoji in
                        Button(action: {
                            saveRecent(emoji)
                            onSelect(emoji)
                        }) {
                            Text(emoji)
                                .font(.system(size: 26))
                        }
                    }
                }
                .padding(.horizontal, 6)
            }
            .frame(height: 190)
        }
    }
    
    func saveRecent(_ emoji: String) {
        recentEmojis.removeAll { $0 == emoji }
        recentEmojis.insert(emoji, at: 0)
        if recentEmojis.count > 24 {
            recentEmojis = Array(recentEmojis.prefix(24))
        }
        UserDefaults.standard.set(recentEmojis, forKey: "ProKey_RecentEmojis")
    }
}
struct ClipboardPanelView: View {
    @ObservedObject var manager = ClipboardManager.shared
    let onSelect: (String) -> Void
    let onClose: () -> Void
    
    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text("Lịch sử Clipboard")
                    .font(.system(size: 14, weight: .bold))
                Spacer()
                Button("Xóa hết") {
                    manager.clearAll()
                }
                .font(.system(size: 12))
                .foregroundColor(.red)
                
                Button("Đóng") {
                    onClose()
                }
                .font(.system(size: 13, weight: .semibold))
                .padding(.leading, 8)
            }
            .padding(.horizontal, 8)
            
            if manager.items.isEmpty {
                Spacer()
                Text("Chưa có nội dung nào được sao chép")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                Spacer()
            } else {
                ScrollView {
                    VStack(spacing: 6) {
                        ForEach(manager.items, id: \.self) { item in
                            Button(action: { onSelect(item) }) {
                                Text(item)
                                    .font(.system(size: 14))
                                    .foregroundColor(.primary)
                                    .lineLimit(2)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(8)
                                    .background(Color.gray.opacity(0.15))
                                    .cornerRadius(6)
                            }
                        }
                    }
                    .padding(.horizontal, 8)
                }
            }
        }
        .frame(height: 230)
    }
}

struct SnippetsPanelView: View {
    @ObservedObject var manager = SnippetsManager.shared
    let onSelect: (String) -> Void
    let onClose: () -> Void
    
    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text("Mẫu câu gõ tắt")
                    .font(.system(size: 14, weight: .bold))
                Spacer()
                Button("+ Lưu từ Clipboard") {
                    if let clip = UIPasteboard.general.string {
                        manager.addSnippet(clip)
                    }
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.blue)
                
                Button("Đóng") {
                    onClose()
                }
                .font(.system(size: 13, weight: .semibold))
                .padding(.leading, 8)
            }
            .padding(.horizontal, 8)
            
            ScrollView {
                VStack(spacing: 6) {
                    ForEach(manager.snippets, id: \.self) { item in
                        Text(item)
                            .font(.system(size: 14))
                            .foregroundColor(.primary)
                            .lineLimit(2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8)
                            .background(Color.gray.opacity(0.15))
                            .cornerRadius(6)
                            .onTapGesture {
                                onSelect(item)
                            }
                            .onLongPressGesture {
                                manager.deleteSnippet(item)
                            }
                    }
                }
                .padding(.horizontal, 8)
            }
        }
        .frame(height: 230)
    }
}
