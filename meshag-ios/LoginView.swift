import AuthenticationServices
import Combine
import SwiftUI

struct LoginView: View {
    @EnvironmentObject var appState: AppState
    private let backgroundColor = Color(red: 0.06, green: 0.10, blue: 0.17)
    
    var body: some View {
        VStack(spacing: 24) {
            // Header at top
            VStack(spacing: 8) {
                Text("Connect Broker")
                    .font(.largeTitle.bold())
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white)
                Text("Sync your portfolio securely.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.7))
            }
            .padding(.horizontal)
            .padding(.top, 24)
            
            Spacer()
            
            // Error message
            if let error = appState.loginError {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                    .padding(.bottom, 8)
            }
            
            // Broker login buttons
            VStack(spacing: 12) {
                ForEach(Broker.allCases, id: \.self) { broker in
                    BrokerLoginButton(
                        broker: broker,
                        isLoading: appState.isLoggingIn
                    ) {
                        Task {
                            await triggerLogin(broker: broker)
                        }
                    }
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 8)
            
            // Demo login (for testing without credentials)
            #if DEBUG
            Button("Skip (Demo Mode)") {
                appState.signInDemo()
            }
            .font(.footnote)
            .foregroundStyle(.white.opacity(0.5))
            .padding(.bottom, 8)
            #endif
            
            Text("All credentials are stored locally on your device and secured.")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .padding(.horizontal)
                .padding(.bottom, 16)
        }
        .padding(.vertical)
        .background(backgroundColor.ignoresSafeArea())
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

// MARK: - Broker Login Button

struct BrokerLoginButton: View {
    let broker: Broker
    var isLoading: Bool = false
    let action: () -> Void
    
    private var brokerColor: Color {
        switch broker {
        case .zerodha:
            return Color(red: 0.94, green: 0.42, blue: 0.18) // Orange
        // case .groww:
        //     return Color(red: 0.38, green: 0.87, blue: 0.49) // Green
        // case .angelone:
        //     return Color(red: 0.13, green: 0.45, blue: 0.96) // Blue
        // case .upstox:
        //     return Color(red: 0.51, green: 0.22, blue: 0.78) // Purple
        // case .dhan:
        //     return Color(red: 0.0, green: 0.69, blue: 0.94) // Cyan
        }
    }
    
    private var brokerIcon: String {
        switch broker {
        case .zerodha: return "chart.line.uptrend.xyaxis"
        // case .groww: return "leaf.fill"
        // case .angelone: return "star.fill"
        // case .upstox: return "arrow.up.right"
        // case .dhan: return "bitcoinsign.circle.fill"
        }
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(0.9)
                } else {
                    Image(systemName: brokerIcon)
                        .font(.system(size: 18, weight: .semibold))
                }
                
                Text(isLoading ? "Connecting..." : "Login with \(broker.displayName)")
                    .font(.headline)
                    .fontWeight(.semibold)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(brokerColor)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .shadow(color: brokerColor.opacity(0.4), radius: 8, y: 4)
        }
        .disabled(isLoading)
        .opacity(isLoading ? 0.8 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: isLoading)
    }
}

#Preview {
    LoginView()
        .environmentObject(AppState())
}
