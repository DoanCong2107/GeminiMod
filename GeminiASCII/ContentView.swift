import SwiftUI

final class AppThemeState: ObservableObject {
    @Published var bgHex: String = "#0d1f57"
    @Published var isLight: Bool = false
    @Published var isLoading: Bool = true
    @Published var loadError: String? = nil
    @Published var reloadToken: UUID = UUID()
}

struct ContentView: View {
    @StateObject private var state = AppThemeState()

    var body: some View {
        ZStack {
            // Seamless notch / status-bar OLED backdrop tinted live by active ASCII theme
            Color(hex: state.bgHex)
                .ignoresSafeArea()

            // Respect top safe area so ALL Gemini header items (=, Gemini Auto, edit icon, avatar)
            // always align perfectly on ONE single row right below the iPhone XS status bar & notch!
            GeminiWebView(state: state)
                .ignoresSafeArea(.container, edges: .bottom)

            if state.isLoading && state.loadError == nil {
                VStack(spacing: 14) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: state.isLight ? .black : .white))
                        .scaleEffect(1.25)
                    Text("Gemini ASCII")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundColor(state.isLight ? .black.opacity(0.8) : .white.opacity(0.88))
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 18)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .transition(.opacity)
            }

            if let err = state.loadError {
                VStack(spacing: 14) {
                    Image(systemName: "wifi.exclamationmark")
                        .font(.system(size: 34, weight: .medium))
                        .foregroundColor(.yellow)
                    Text("Không thể tải Gemini")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                    Text(err)
                        .font(.system(size: 13))
                        .foregroundColor(.white.opacity(0.75))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                    Button(action: {
                        state.loadError = nil
                        state.isLoading = true
                        state.reloadToken = UUID()
                    }) {
                        Text("Thử lại")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(.black)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 10)
                            .background(Color.yellow, in: Capsule())
                    }
                }
                .padding(24)
                .background(Color.black.opacity(0.78), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .padding(.horizontal, 28)
            }
        }
        .preferredColorScheme(state.isLight ? .light : .dark)
        .animation(.easeOut(duration: 0.22), value: state.isLoading)
    }
}

extension Color {
    init(hex: String) {
        let clean = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: clean).scanHexInt64(&int)
        let r, g, b: Double
        if clean.count == 6 {
            r = Double((int >> 16) & 0xFF) / 255.0
            g = Double((int >> 8) & 0xFF) / 255.0
            b = Double(int & 0xFF) / 255.0
        } else {
            r = 0.05; g = 0.12; b = 0.34
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1.0)
    }
}
