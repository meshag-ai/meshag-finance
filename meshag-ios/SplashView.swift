import SwiftUI

struct SplashView: View {
    @EnvironmentObject private var appState: AppState
    @State private var isAnimating = false

    var body: some View {
        ZStack {
            Color(.systemBackground)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                Image(systemName: "bolt.fill")
                    .symbolRenderingMode(.hierarchical)
                    .font(.system(size: 64, weight: .bold))
                    .foregroundStyle(.tint)
                    .scaleEffect(isAnimating ? 1.0 : 0.8)
                    .animation(.spring(response: 0.6, dampingFraction: 0.7).repeatCount(2, autoreverses: true), value: isAnimating)

                Text("Meshag")
                    .font(.title.bold())
                    .foregroundStyle(.primary)

                Text("Connecting your messages")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .onAppear {
            isAnimating = true
            // Simulate loading work, then finish splash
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
