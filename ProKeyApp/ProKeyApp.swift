import SwiftUI

@main
struct ProKeyApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @State private var testText = ""
    
    var body: some View {
        NavigationView {
            List {
                Section(header: Text("Kích hoạt bàn phím")) {
                    Button(action: {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }) {
                        HStack {
                            Image(systemName: "keyboard")
                                .foregroundColor(.blue)
                            Text("Mở Cài đặt để bật ProKey")
                                .fontWeight(.semibold)
                        }
                    }
                    Text("Vào Cài đặt > Bàn phím > Thêm bàn phím mới > Chọn ProKey > Bật Cho phép truy cập đầy đủ.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Section(header: Text("Gõ thử tại đây")) {
                    TextField("Chạm vào đây để test bàn phím...", text: $testText)
                        .padding(.vertical, 8)
                }
            }
            .navigationTitle("ProKey Studio")
        }
    }
}
