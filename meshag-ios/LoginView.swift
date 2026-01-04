import SwiftUI
import Combine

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

            // Login button at bottom
            Button(action: {
                appState.signInDemo()
            }) {
                HStack {
                    Spacer(minLength: 0)
                    Text("Login with Zerodha")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .tint(.blue)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .padding(.horizontal)
            .padding(.bottom, 24)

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
}

#Preview {
    LoginView()
        .environmentObject(AppState())
}
