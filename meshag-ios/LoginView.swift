import SwiftUI
import Combine

struct LoginView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            VStack(spacing: 8) {
                Text("Connect Broker")
                    .font(.largeTitle.bold())
                    .multilineTextAlignment(.center)
                Text("Sync your portfolio securely.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal)

            Button(action: {
                appState.signInDemo()
            }) {
                HStack(spacing: 12) {
                    // Placeholder broker logo circle
                    ZStack {
                        Circle()
                            .fill(Color.blue)
                            .frame(width: 28, height: 28)
                        Text("Z")
                            .font(.headline)
                            .foregroundStyle(.white)
                    }
                    Text("Login with Zerodha")
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .tint(.blue)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .padding(.horizontal)

            Spacer()
        }
        .padding(.vertical)
        .background(Color(.systemBackground))
    }
}

#Preview {
    LoginView()
        .environmentObject(AppState())
}
