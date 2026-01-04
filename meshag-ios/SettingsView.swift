import SwiftUI

// MARK: - Bundle Extension for App Version

extension Bundle {
    var appVersion: String {
        infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }
    
    var buildNumber: String {
        infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }
}

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @StateObject private var aiConfigManager = AIConfigurationManager.shared
    @State private var showAddAIModel = false
    
    private let backgroundColor = Color(red: 0.06, green: 0.10, blue: 0.17)
    private let cardColor = Color(red: 0.09, green: 0.13, blue: 0.20)
    
    var body: some View {
        NavigationStack {
            List {
                // Account Section
                Section {
                    if let session = appState.currentSession {
                        HStack(spacing: 16) {
                            ZStack {
                                Circle()
                                    .fill(Color.blue.opacity(0.2))
                                Image(systemName: "person.fill")
                                    .foregroundStyle(.blue)
                            }
                            .frame(width: 50, height: 50)
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text(session.userName)
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                Text(session.email ?? session.userId)
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.6))
                            }
                            
                            Spacer()
                            
                            Text(session.broker.displayName)
                                .font(.caption.bold())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.orange.opacity(0.2))
                                .foregroundStyle(.orange)
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                        }
                        .listRowBackground(cardColor)
                    }
                } header: {
                    Text("Account")
                        .foregroundStyle(.white.opacity(0.6))
                }
                
                // AI Models Section
                Section {
                    // Default / No model configured
                    if aiConfigManager.configurations.isEmpty {
                        HStack {
                            Label("Default", systemImage: "cpu.fill")
                                .foregroundStyle(.white)
                            Spacer()
                            Text("Perplexity Sonar Pro")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        .listRowBackground(cardColor)
                    } else {
                        // List configured models
                        ForEach(aiConfigManager.configurations) { config in
                            AIModelRow(
                                config: config,
                                isSelected: aiConfigManager.selectedConfigurationId == config.id,
                                onSelect: {
                                    aiConfigManager.setDefault(config)
                                },
                                onDelete: {
                                    aiConfigManager.removeConfiguration(config)
                                }
                            )
                            .listRowBackground(cardColor)
                        }
                    }
                    
                    // Add Model Button
                    Button {
                        showAddAIModel = true
                    } label: {
                        Label("Add Model", systemImage: "plus.circle.fill")
                            .foregroundStyle(.blue)
                    }
                    .listRowBackground(cardColor)
                } header: {
                    Text("AI Models")
                        .foregroundStyle(.white.opacity(0.6))
                }
                
                // Connected Brokers Section
                Section {
                    if let broker = appState.currentSession?.broker {
                        HStack {
                            Label(broker.displayName, systemImage: "checkmark.circle.fill")
                                .foregroundStyle(.white)
                            Spacer()
                            Text("Connected")
                                .font(.caption)
                                .foregroundStyle(.green)
                        }
                        .listRowBackground(cardColor)
                    }
                } header: {
                    Text("Connected Brokers")
                        .foregroundStyle(.white.opacity(0.6))
                }
                
                // Help & Support Section
                Section {
                    // Email Us
                    Button {
                        if let url = URL(string: "mailto:abhishek@meshag.sh") {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        HStack {
                            Label("Email Us", systemImage: "envelope.fill")
                                .foregroundStyle(.white)
                            Spacer()
                            Text("abhishek@meshag.sh")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.5))
                        }
                    }
                    .listRowBackground(cardColor)
                    
                    // Twitter/X
                    Button {
                        if let url = URL(string: "https://x.com/abhiskrj") {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        HStack {
                            Label("Follow on X", systemImage: "bubble.left.fill")
                                .foregroundStyle(.white)
                            Spacer()
                            Text("@abhiskrj")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.5))
                        }
                    }
                    .listRowBackground(cardColor)
                } header: {
                    Text("Help & Support")
                        .foregroundStyle(.white.opacity(0.6))
                }
                
                // Legal Section
                Section {
                    Link(destination: URL(string: "https://meshag.sh/privacy")!) {
                        HStack {
                            Label("Privacy Policy", systemImage: "hand.raised.fill")
                                .foregroundStyle(.white)
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.5))
                        }
                    }
                    .listRowBackground(cardColor)
                    
                    Link(destination: URL(string: "https://meshag.sh/terms")!) {
                        HStack {
                            Label("Terms of Service", systemImage: "doc.text.fill")
                                .foregroundStyle(.white)
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.5))
                        }
                    }
                    .listRowBackground(cardColor)
                } header: {
                    Text("Legal")
                        .foregroundStyle(.white.opacity(0.6))
                }
                
                // Sign Out Section
                Section {
                    Button(role: .destructive) {
                        appState.signOut()
                        dismiss()
                    } label: {
                        HStack {
                            Spacer()
                            Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                                .foregroundStyle(.red)
                            Spacer()
                        }
                    }
                    .listRowBackground(cardColor)
                }
                
                // App Version
                Section {
                    HStack {
                        Spacer()
                        VStack(spacing: 4) {
                            Text("Meshag")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.white.opacity(0.5))
                            Text("Version \(Bundle.main.appVersion) (\(Bundle.main.buildNumber))")
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.3))
                        }
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                }
            }
            .scrollContentBackground(.hidden)
            .background(backgroundColor)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarBackground(backgroundColor, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundStyle(.blue)
                }
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showAddAIModel) {
            AddAIModelView(configManager: aiConfigManager)
        }
    }
}

// MARK: - AI Model Row

private struct AIModelRow: View {
    let config: AIConfiguration
    let isSelected: Bool
    let onSelect: () -> Void
    let onDelete: () -> Void
    
    private var providerColor: Color {
        switch config.provider {
        case .perplexity: return .teal
        case .openai: return .green
        case .gemini: return .blue
        case .claude: return .orange
        }
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Provider icon
            Image(config.provider.imageName)
                .resizable()
                .scaledToFit()
                .frame(width: 24, height: 24)
                .padding(4)
                .background(providerColor.opacity(0.15))
                .clipShape(Circle())
            
            // Model info
            VStack(alignment: .leading, spacing: 2) {
                Text(config.model.name)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white)
                Text(config.provider.displayName)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.5))
            }
            
            Spacer()
            
            // Selected indicator
            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            onSelect()
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                onDelete()
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}

#Preview {
    SettingsView()
        .environmentObject(AppState(isAuthenticated: true, isSplashFinished: true))
}
