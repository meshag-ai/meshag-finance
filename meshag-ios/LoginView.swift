import AuthenticationServices
import SwiftUI

struct LoginView: View {
    @EnvironmentObject var appState: AppState
    @State private var isVisible = false
    
    // Editorial minimalism palette (matching splash)
    private let backgroundColor = Color(red: 0.067, green: 0.067, blue: 0.067)
    private let textPrimary = Color(red: 0.96, green: 0.96, blue: 0.95)
    private let textSecondary = Color(red: 0.96, green: 0.96, blue: 0.95).opacity(0.5)
    private let cardColor = Color(red: 0.10, green: 0.10, blue: 0.10)
    
    var body: some View {
        ZStack {
            backgroundColor.ignoresSafeArea()
            
            // Subtle noise texture
            NoiseTexture()
                .opacity(0.03)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                Spacer()
                
                // Header
                headerSection
                
                Spacer()
                Spacer()
                
                // Broker buttons
                brokersSection
                
                Spacer()
                
                // Footer
                footerSection
            }
            .padding(.horizontal, 32)
            .opacity(isVisible ? 1 : 0)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.8)) {
                isVisible = true
            }
        }
    }
    
    // MARK: - Header Section
    
    private var headerSection: some View {
        VStack(spacing: 16) {
            Text("CONNECT")
                .font(.system(size: 13, weight: .medium))
                .tracking(4)
                .foregroundStyle(textSecondary)
            
            Text("Choose your broker")
                .font(.system(size: 28, weight: .light))
                .tracking(1)
                .foregroundStyle(textPrimary)
        }
    }
    
    // MARK: - Brokers Section
    
    private var brokersSection: some View {
        VStack(spacing: 12) {
            // Error message
            if let error = appState.loginError {
                Text(error)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(.red.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .padding(.bottom, 8)
            }
            
            ForEach(Broker.allCases, id: \.self) { broker in
                BrokerButton(
                    broker: broker,
                    isLoading: appState.isLoggingIn,
                    textPrimary: textPrimary,
                    cardColor: cardColor
                ) {
                    Task {
                        await triggerLogin(broker: broker)
                    }
                }
            }
            
            #if DEBUG
            // Demo mode - subtle
            Button("Skip · Demo Mode") {
                appState.signInDemo()
            }
            .font(.system(size: 12, weight: .regular))
            .foregroundStyle(textSecondary)
            .padding(.top, 16)
            #endif
        }
    }
    
    // MARK: - Footer Section
    
    private var footerSection: some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 10, weight: .medium))
                Text("Credentials stored locally on your device")
                    .font(.system(size: 11, weight: .medium))
                    .tracking(0.3)
            }
            .foregroundStyle(textSecondary)
        }
        .padding(.bottom, 48)
    }
    
    @MainActor
    private func triggerLogin(broker: Broker) async {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first else {
            return
        }
        await appState.signIn(broker: broker, presentationAnchor: window)
    }
}

// MARK: - Broker Button

private struct BrokerButton: View {
    let broker: Broker
    var isLoading: Bool = false
    let textPrimary: Color
    let cardColor: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                // Broker icon
                brokerIcon
                    .frame(width: 24, height: 24)
                
                Text(isLoading ? "Connecting..." : broker.displayName)
                    .font(.system(size: 15, weight: .medium))
                    .tracking(0.5)
                
                Spacer()
                
                if isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: textPrimary))
                        .scaleEffect(0.8)
                } else {
                    Image(systemName: "arrow.right")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(textPrimary.opacity(0.4))
                }
            }
            .foregroundStyle(textPrimary)
            .padding(.horizontal, 20)
            .padding(.vertical, 18)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(cardColor)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(textPrimary.opacity(0.08), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
        .disabled(isLoading)
        .opacity(isLoading ? 0.7 : 1.0)
    }
    
    @ViewBuilder
    private var brokerIcon: some View {
        switch broker {
        case .zerodha:
            // Zerodha's signature "Z" style
            ZStack {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color(red: 0.94, green: 0.42, blue: 0.18).opacity(0.15))
                Text("Z")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(red: 0.94, green: 0.42, blue: 0.18))
            }
        }
    }
}

#Preview {
    LoginView()
        .environmentObject(AppState())
}
