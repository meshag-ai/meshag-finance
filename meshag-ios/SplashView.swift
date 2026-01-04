import SwiftUI

struct SplashView: View {
    @EnvironmentObject private var appState: AppState
    @State private var isVisible = false
    @State private var showPrivacyPolicy = false
    
    // Editorial minimalism palette
    private let backgroundColor = Color(red: 0.067, green: 0.067, blue: 0.067) // #111111 - warm charcoal
    private let textPrimary = Color(red: 0.96, green: 0.96, blue: 0.95)        // #F5F5F3 - off-white
    private let textSecondary = Color(red: 0.96, green: 0.96, blue: 0.95).opacity(0.5)
    private let accentMuted = Color(red: 0.45, green: 0.55, blue: 0.52)        // Muted teal-sage
    
    var body: some View {
        ZStack {
            backgroundColor.ignoresSafeArea()
            
            // Subtle noise texture overlay
            NoiseTexture()
                .opacity(0.03)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                Spacer()
                Spacer()
                
                // Logo mark
                logoSection
                
                Spacer()
                
                // Bottom section with button
                bottomSection
            }
            .opacity(isVisible ? 1 : 0)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.8)) {
                isVisible = true
            }
        }
    }
    
    // MARK: - Logo Section
    
    private var logoSection: some View {
        VStack(spacing: 20) {
            // App name with generous letter spacing
            Text("MESHAG")
                .font(.system(size: 42, weight: .light, design: .default))
                .tracking(12)
                .foregroundStyle(textPrimary)
            
            // Thin separator line
            Rectangle()
                .fill(textPrimary.opacity(0.15))
                .frame(width: 40, height: 1)
            
            // Tagline
            Text("Your portfolio, privately.")
                .font(.system(size: 15, weight: .regular, design: .default))
                .foregroundStyle(textSecondary)
                .tracking(0.5)
        }
    }
    
    // MARK: - Bottom Section
    
    private var bottomSection: some View {
        VStack(spacing: 16) {
            // Privacy note - understated
            HStack(spacing: 6) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 10, weight: .medium))
                Text("100% on-device · Your data never leaves")
                    .font(.system(size: 11, weight: .medium))
                    .tracking(0.3)
            }
            .foregroundStyle(textSecondary)
            
            // Continue button - minimal, confident
            Button {
                appState.finishSplash()
            } label: {
                Text("Continue")
                    .font(.system(size: 15, weight: .medium))
                    .tracking(0.5)
                    .foregroundStyle(backgroundColor)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(textPrimary)
                    )
            }
            .buttonStyle(.plain)
            
            // Privacy policy link
            Button {
                showPrivacyPolicy = true
            } label: {
                Text("Privacy Policy")
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(textSecondary)
                    .underline(color: textSecondary.opacity(0.5))
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
        .padding(.horizontal, 32)
        .padding(.bottom, 48)
        .sheet(isPresented: $showPrivacyPolicy) {
            if let url = URL(string: "https://meshag.sh/privacy") {
                SafariView(url: url)
                    .ignoresSafeArea()
            }
        }
    }
}

// MARK: - Noise Texture

struct NoiseTexture: View {
    var body: some View {
        Canvas { context, size in
            for _ in 0..<Int(size.width * size.height * 0.02) {
                let x = CGFloat.random(in: 0..<size.width)
                let y = CGFloat.random(in: 0..<size.height)
                let opacity = Double.random(in: 0.3...1.0)
                
                context.fill(
                    Path(ellipseIn: CGRect(x: x, y: y, width: 1, height: 1)),
                    with: .color(.white.opacity(opacity))
                )
            }
        }
    }
}

#Preview {
    SplashView()
        .environmentObject(AppState())
}
