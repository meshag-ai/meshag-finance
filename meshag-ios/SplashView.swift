import Combine
import SwiftUI

struct SplashView: View {
    @EnvironmentObject private var appState: AppState
    @State private var isAnimating = false

    // Customize these to match your assets/colors
    private let backgroundColor = Color(red: 0.06, green: 0.10, blue: 0.17) // Deep navy
    private let cardColor = Color(red: 0.09, green: 0.13, blue: 0.20)      // Slightly lighter navy
    private let accent = Color.blue

    var body: some View {
        ZStack {
            backgroundColor.ignoresSafeArea()

            VStack(spacing: 24) {
                Spacer(minLength: 24)

                // Branding header
                HStack(spacing: 10) {
                    Image("brand-image")
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 24)
                        .accessibilityLabel("Brand logo")
                    Text("MeshAG")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .opacity(0.95)

                // Image card
                ZStack {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(cardColor)
                        .shadow(color: .black.opacity(0.25), radius: 12, x: 0, y: 8)

                    // Replace with your asset image if available:
                    // Image("privacy_lock")
                    //     .resizable()
                    //     .scaledToFill()
                    //     .clipped()
                    Image(systemName: "lock.shield.fill")
                        .symbolRenderingMode(.hierarchical)
                        .font(.system(size: 240, weight: .bold))
                        .foregroundStyle(Color.green.opacity(0.9))
                        .scaleEffect(isAnimating ? 1.0 : 0.94)
                        .animation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true), value: isAnimating)
                }
                .frame(height: 260)
                .padding(.horizontal, 24)

                // Title
                Text("Private by Design")
                    .font(.system(.title, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)

                // Key points
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "lock.circle.fill")
                            .foregroundStyle(Color.green.opacity(0.9))
                        Text("Stored 100% locally on your device")
                            .font(.system(.body, design: .rounded))
                            .foregroundStyle(.white.opacity(0.85))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "eye.slash.circle.fill")
                            .foregroundStyle(Color.green.opacity(0.9))
                        Text("We never see your financial information")
                            .font(.system(.body, design: .rounded))
                            .foregroundStyle(.white.opacity(0.85))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "shield.checkerboard")
                            .foregroundStyle(Color.green.opacity(0.9))
                        Text("Private by design with end-to-end protection")
                            .font(.system(.body, design: .rounded))
                            .foregroundStyle(.white.opacity(0.85))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.horizontal, 28)

                Spacer()

                VStack(spacing: 8) {
                    // Continue button
                    Button {
                        appState.finishSplash()
                    } label: {
                        Text("Continue")
                            .font(.system(.headline, design: .rounded))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(.plain)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(accent)
                            .shadow(color: accent.opacity(0.35), radius: 10, x: 0, y: 6)
                    )
                    .foregroundStyle(.white)

                    // Privacy policy link
                    Button {
                        // TODO: Present privacy policy (SafariView or in-app sheet)
                    } label: {
                        Text("Read Privacy Policy")
                            .font(.system(.footnote, design: .rounded))
                            .foregroundStyle(.white.opacity(0.6))
                            .padding(.top, 2)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
        .onAppear {
            isAnimating = true

            // If you still want auto-advance, keep this:
             DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                 appState.finishSplash()
             }
        }
    }
}

#Preview {
    SplashView()
        .environmentObject(AppState())
}

