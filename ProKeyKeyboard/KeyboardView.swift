import SwiftUI
import UIKit

struct KeyboardView: View {
    var insertText: (String) -> Void
    var deleteBackward: () -> Void
    var nextKeyboard: () -> Void
    
    @State private var isShift = false
    @State private var isSymbols = false
    
    let numbers = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
    let row1 = ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"]
    let row2 = ["a", "s", "d", "f", "g", "h", "j", "k", "l"]
    let row3 = ["z", "x", "c", "v", "b", "n", "m"]
    
    let sym1 = ["[", "]", "{", "}", "#", "%", "^", "*", "+", "="]
    let sym2 = ["_", "\\", "|", "~", "<", ">", "€", "£", "¥", "•"]
    let sym3 = [".", ",", "?", "!", "'", "\"", "@", "/", "-"]
    
    func triggerHaptic() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }
    
    var body: some View {
        VStack(spacing: 7) {
            // Thanh công cụ nhanh phía trên
            HStack(spacing: 12) {
                Button(action: {
                    triggerHaptic()
                    if let pasteString = UIPasteboard.general.string {
                        insertText(pasteString)
                    }
                }) {
                    Label("Dán", systemImage: "doc.on.clipboard")
                        .font(.caption.bold())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color(UIColor.secondarySystemBackground))
                        .cornerRadius(8)
                }
                
                Spacer()
                
                Text("ProKey")
                    .font(.caption2.bold())
                    .foregroundColor(.secondary)
                
                Spacer()
                
                Button(action: {
                    triggerHaptic()
                    insertText("\n")
                }) {
                    Label("Enter", systemImage: "return")
                        .font(.caption.bold())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.blue.opacity(0.15))
                        .foregroundColor(.blue)
                        .cornerRadius(8)
                }
            }
            .padding(.horizontal, 6)
            .padding(.top, 4)
            
            // Hàng số
            HStack(spacing: 4) {
                ForEach(numbers, id: \.self) { num in
                    KeyButton(label: num) {
                        triggerHaptic()
                        insertText(num)
                    }
                }
            }
            
            // Hàng 1
            HStack(spacing: 4) {
                ForEach(isSymbols ? sym1 : row1, id: \.self) { key in
                    let char = isShift && !isSymbols ? key.uppercased() : key
                    KeyButton(label: char) {
                        triggerHaptic()
                        insertText(char)
                        if isShift { isShift = false }
                    }
                }
            }
            
            // Hàng 2
            HStack(spacing: 4) {
                ForEach(isSymbols ? sym2 : row2, id: \.self) { key in
                    let char = isShift && !isSymbols ? key.uppercased() : key
                    KeyButton(label: char) {
                        triggerHaptic()
                        insertText(char)
                        if isShift { isShift = false }
                    }
                }
            }
            .padding(.horizontal, isSymbols ? 0 : 14)
            
            // Hàng 3 (Shift + Chữ + Xóa)
            HStack(spacing: 4) {
                Button(action: {
                    triggerHaptic()
                    isShift.toggle()
                }) {
                    Image(systemName: isShift ? "shift.fill" : "shift")
                        .frame(width: 38, height: 42)
                        .background(isShift ? Color.blue : Color(UIColor.systemGray3))
                        .foregroundColor(isShift ? .white : .primary)
                        .cornerRadius(6)
                }
                
                ForEach(isSymbols ? sym3 : row3, id: \.self) { key in
                    let char = isShift && !isSymbols ? key.uppercased() : key
                    KeyButton(label: char) {
                        triggerHaptic()
                        insertText(char)
                        if isShift { isShift = false }
                    }
                }
                
                Button(action: {
                    triggerHaptic()
                    deleteBackward()
                }) {
                    Image(systemName: "delete.left")
                        .frame(width: 38, height: 42)
                        .background(Color(UIColor.systemGray3))
                        .foregroundColor(.primary)
                        .cornerRadius(6)
                }
            }
            
            // Hàng 4 (123 + Quả cầu đổi bàn phím + Space + Dấu chấm)
            HStack(spacing: 5) {
                Button(action: {
                    triggerHaptic()
                    isSymbols.toggle()
                }) {
                    Text(isSymbols ? "ABC" : "123")
                        .font(.subheadline.bold())
                        .frame(width: 44, height: 42)
                        .background(Color(UIColor.systemGray3))
                        .foregroundColor(.primary)
                        .cornerRadius(6)
                }
                
                Button(action: {
                    triggerHaptic()
                    nextKeyboard()
                }) {
                    Image(systemName: "globe")
                        .frame(width: 40, height: 42)
                        .background(Color(UIColor.systemGray3))
                        .foregroundColor(.primary)
                        .cornerRadius(6)
                }
                
                Button(action: {
                    triggerHaptic()
                    insertText(" ")
                }) {
                    Text("khoảng cách")
                        .font(.subheadline)
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .background(Color(UIColor.systemBackground))
                        .foregroundColor(.primary)
                        .cornerRadius(6)
                        .shadow(color: .black.opacity(0.15), radius: 0.5, y: 1)
                }
                
                KeyButton(label: ".", width: 40) {
                    triggerHaptic()
                    insertText(".")
                }
            }
        }
        .padding(.horizontal, 4)
        .padding(.bottom, 6)
        .background(Color(UIColor.systemGray5))
    }
}

struct KeyButton: View {
    let label: String
    var width: CGFloat? = nil
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.title3)
                .frame(maxWidth: width == nil ? .infinity : width)
                .frame(height: 42)
                .background(Color(UIColor.systemBackground))
                .foregroundColor(.primary)
                .cornerRadius(6)
                .shadow(color: .black.opacity(0.15), radius: 0.5, y: 1)
        }
    }
}
