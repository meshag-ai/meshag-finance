import SwiftUI

// MARK: - URL Extension for Sheet

extension URL: @retroactive Identifiable {
    public var id: String { absoluteString }
}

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
    @State private var safariURL: URL?
    
    // Editorial minimalism palette
    private let backgroundColor = Color(red: 0.067, green: 0.067, blue: 0.067)
    private let textPrimary = Color(red: 0.96, green: 0.96, blue: 0.95)
    private let textSecondary = Color(red: 0.96, green: 0.96, blue: 0.95).opacity(0.5)
    private let cardColor = Color(red: 0.10, green: 0.10, blue: 0.10)
    private let dividerColor = Color(red: 0.96, green: 0.96, blue: 0.95).opacity(0.08)
    
    var body: some View {
        NavigationStack {
            ZStack {
                backgroundColor.ignoresSafeArea()
                
                // Subtle noise texture
                NoiseTexture()
                    .opacity(0.03)
                    .ignoresSafeArea()
                
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 32) {
                        // Header
                        header
                        
                        // Account Section
                        accountSection
                        
                        // AI Models Section
                        aiModelsSection
                        
                        // Connected Brokers Section
                        brokersSection
                        
                        // Help & Support Section
                        helpSection
                        
                        // Legal Section
                        legalSection
                        
                        // Sign Out
                        signOutButton
                        
                        // App Version
                        versionFooter
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 16)
                    .padding(.bottom, 48)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showAddAIModel) {
            AddAIModelView(configManager: aiConfigManager)
        }
        .sheet(item: $safariURL) { url in
            SafariView(url: url)
                .ignoresSafeArea()
        }
    }
    
    // MARK: - Header
    
    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("SETTINGS")
                    .font(.system(size: 11, weight: .medium))
                    .tracking(3)
                    .foregroundStyle(textSecondary)
                
                Text("Preferences")
                    .font(.system(size: 20, weight: .light))
                    .tracking(0.5)
                    .foregroundStyle(textPrimary)
            }
            
            Spacer()
            
            Button {
                dismiss()
            } label: {
                Text("Done")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(textPrimary.opacity(0.7))
            }
        }
    }
    
    // MARK: - Account Section
    
    private var accountSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("ACCOUNT")
            
            if let session = appState.currentSession {
                HStack(spacing: 16) {
                    // Avatar
                    ZStack {
                        Circle()
                            .fill(textPrimary.opacity(0.1))
                        Text(String(session.userName.prefix(1)).uppercased())
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(textPrimary.opacity(0.6))
                    }
                    .frame(width: 48, height: 48)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(session.userName)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(textPrimary)
                        
                        Text(session.email ?? session.userId)
                            .font(.system(size: 12, weight: .regular))
                            .foregroundStyle(textSecondary)
                    }
                    
                    Spacer()
                    
                    Text(session.broker.displayName)
                        .font(.system(size: 10, weight: .medium))
                        .tracking(0.5)
                        .foregroundStyle(textSecondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(cardColor)
                        )
                }
                .padding(16)
                .background(settingsCardBackground)
            }
        }
    }
    
    // MARK: - AI Models Section
    
    private var aiModelsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("AI MODELS")
            
            VStack(spacing: 0) {
                if aiConfigManager.configurations.isEmpty {
                    // Default model
                    HStack {
                        HStack(spacing: 10) {
                            Image(systemName: "cpu")
                                .font(.system(size: 14, weight: .light))
                                .foregroundStyle(textSecondary)
                            
                            Text("Default")
                                .font(.system(size: 14, weight: .regular))
                                .foregroundStyle(textPrimary)
                        }
                        
                        Spacer()
                        
                        Text("Perplexity Sonar Pro")
                            .font(.system(size: 12, weight: .regular))
                            .foregroundStyle(textSecondary)
                    }
                    .padding(16)
                } else {
                    ForEach(Array(aiConfigManager.configurations.enumerated()), id: \.element.id) { index, config in
                        AIModelRow(
                            config: config,
                            isSelected: aiConfigManager.selectedConfigurationId == config.id,
                            textPrimary: textPrimary,
                            textSecondary: textSecondary,
                            onSelect: {
                                aiConfigManager.setDefault(config)
                            },
                            onDelete: {
                                aiConfigManager.removeConfiguration(config)
                            }
                        )
                        
                        if index < aiConfigManager.configurations.count - 1 {
                            Rectangle()
                                .fill(dividerColor)
                                .frame(height: 1)
                                .padding(.leading, 50)
                        }
                    }
                }
                
                Rectangle()
                    .fill(dividerColor)
                    .frame(height: 1)
                
                // Add Model Button
                Button {
                    showAddAIModel = true
                } label: {
                    HStack {
                        HStack(spacing: 10) {
                            Image(systemName: "plus")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(.blue.opacity(0.8))
                            
                            Text("Add Model")
                                .font(.system(size: 14, weight: .regular))
                                .foregroundStyle(.blue.opacity(0.8))
                        }
                        
                        Spacer()
                    }
                    .padding(16)
                }
                .buttonStyle(.plain)
            }
            .background(settingsCardBackground)
        }
    }
    
    // MARK: - Brokers Section
    
    private var brokersSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("CONNECTED BROKERS")
            
            if let broker = appState.currentSession?.broker {
                HStack {
                    HStack(spacing: 10) {
                        Circle()
                            .fill(Color.green.opacity(0.6))
                            .frame(width: 6, height: 6)
                        
                        Text(broker.displayName)
                            .font(.system(size: 14, weight: .regular))
                            .foregroundStyle(textPrimary)
                    }
                    
                    Spacer()
                    
                    Text("Connected")
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(.green.opacity(0.7))
                }
                .padding(16)
                .background(settingsCardBackground)
            }
        }
    }
    
    // MARK: - Help Section
    
    private var helpSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("HELP & SUPPORT")
            
            VStack(spacing: 0) {
                // Email
                Button {
                    if let url = URL(string: "mailto:abhishek@meshag.sh") {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    settingsRow(
                        icon: "envelope",
                        title: "Email Us",
                        subtitle: "abhishek@meshag.sh"
                    )
                }
                .buttonStyle(.plain)
                
                Rectangle()
                    .fill(dividerColor)
                    .frame(height: 1)
                    .padding(.leading, 50)
                
                // Twitter
                Button {
                    if let url = URL(string: "https://x.com/abhiskrj") {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    settingsRow(
                        icon: "at",
                        title: "Follow on X",
                        subtitle: "@abhiskrj"
                    )
                }
                .buttonStyle(.plain)
            }
            .background(settingsCardBackground)
        }
    }
    
    // MARK: - Legal Section
    
    private var legalSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("LEGAL")
            
            VStack(spacing: 0) {
                Button {
                    safariURL = URL(string: "https://meshag.sh/privacy")
                } label: {
                    settingsRow(
                        icon: "hand.raised",
                        title: "Privacy Policy",
                        showArrow: true
                    )
                }
                .buttonStyle(.plain)
                
                Rectangle()
                    .fill(dividerColor)
                    .frame(height: 1)
                    .padding(.leading, 50)
                
                Button {
                    safariURL = URL(string: "https://meshag.sh/terms")
                } label: {
                    settingsRow(
                        icon: "doc.text",
                        title: "Terms of Service",
                        showArrow: true
                    )
                }
                .buttonStyle(.plain)
            }
            .background(settingsCardBackground)
        }
    }
    
    // MARK: - Sign Out Button
    
    private var signOutButton: some View {
        Button {
            appState.signOut()
            dismiss()
        } label: {
            HStack {
                Spacer()
                Text("Sign Out")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.red.opacity(0.8))
                Spacer()
            }
            .padding(16)
            .background(settingsCardBackground)
        }
        .buttonStyle(.plain)
    }
    
    // MARK: - Version Footer
    
    private var versionFooter: some View {
        VStack(spacing: 4) {
            Text("MESHAG")
                .font(.system(size: 10, weight: .medium))
                .tracking(2)
                .foregroundStyle(textSecondary.opacity(0.5))
            
            Text("Version \(Bundle.main.appVersion) (\(Bundle.main.buildNumber))")
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(textSecondary.opacity(0.3))
        }
        .padding(.top, 8)
    }
    
    // MARK: - Helpers
    
    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 11, weight: .medium))
            .tracking(2)
            .foregroundStyle(textSecondary.opacity(0.6))
    }
    
    private var settingsCardBackground: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(cardColor)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(dividerColor, lineWidth: 1)
            )
    }
    
    private func settingsRow(icon: String, title: String, subtitle: String? = nil, showArrow: Bool = false) -> some View {
        HStack {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .light))
                    .foregroundStyle(textSecondary)
                    .frame(width: 20)
                
                Text(title)
                    .font(.system(size: 14, weight: .regular))
                    .foregroundStyle(textPrimary)
            }
            
            Spacer()
            
            if let subtitle = subtitle {
                Text(subtitle)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(textSecondary)
            }
            
            if showArrow {
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(textSecondary.opacity(0.4))
            }
        }
        .padding(16)
    }
}

// MARK: - AI Model Row

private struct AIModelRow: View {
    let config: AIConfiguration
    let isSelected: Bool
    let textPrimary: Color
    let textSecondary: Color
    let onSelect: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        HStack(spacing: 14) {
            // Provider icon
            Image(config.provider.imageName)
                .resizable()
                .scaledToFit()
                .frame(width: 20, height: 20)
                .opacity(0.8)
            
            // Model info
            VStack(alignment: .leading, spacing: 2) {
                Text(config.model.name)
                    .font(.system(size: 14, weight: .regular))
                    .foregroundStyle(textPrimary)
                
                Text(config.provider.displayName)
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(textSecondary)
            }
            
            Spacer()
            
            // Selected indicator
            if isSelected {
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.green.opacity(0.8))
            }
        }
        .padding(16)
        .contentShape(Rectangle())
        .onTapGesture {
            onSelect()
        }
        .contextMenu {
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
