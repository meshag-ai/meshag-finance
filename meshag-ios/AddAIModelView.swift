import SwiftUI

struct AddAIModelView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var configManager: AIConfigurationManager
    
    @State private var selectedProvider: AIProvider = .perplexity
    @State private var selectedModelId: String = "sonar-pro"
    @State private var apiKey: String = ""
    @State private var isValidating = false
    @State private var errorMessage: String?
    @State private var showSuccess = false
    
    // Editorial minimalism palette
    private let backgroundColor = Color(red: 0.067, green: 0.067, blue: 0.067)
    private let textPrimary = Color(red: 0.96, green: 0.96, blue: 0.95)
    private let textSecondary = Color(red: 0.96, green: 0.96, blue: 0.95).opacity(0.5)
    private let cardColor = Color(red: 0.10, green: 0.10, blue: 0.10)
    private let dividerColor = Color(red: 0.96, green: 0.96, blue: 0.95).opacity(0.08)
    
    private var selectedModel: AIModel? {
        selectedProvider.availableModels.first { $0.id == selectedModelId }
    }
    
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
                        
                        // Provider Selection
                        providerSection
                        
                        // Model Selection
                        modelSection
                        
                        // API Key
                        apiKeySection
                        
                        // Messages
                        messageSection
                        
                        // Save Button
                        saveButton
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 16)
                    .padding(.bottom, 48)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
        .onChange(of: selectedProvider) { _, newProvider in
            if let defaultModel = newProvider.availableModels.first(where: { $0.isDefault }) ?? newProvider.availableModels.first {
                selectedModelId = defaultModel.id
            }
        }
    }
    
    // MARK: - Header
    
    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("ADD MODEL")
                    .font(.system(size: 11, weight: .medium))
                    .tracking(3)
                    .foregroundStyle(textSecondary)
                
                Text("Configure AI")
                    .font(.system(size: 20, weight: .light))
                    .tracking(0.5)
                    .foregroundStyle(textPrimary)
            }
            
            Spacer()
            
            Button {
                dismiss()
            } label: {
                Text("Cancel")
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(textSecondary)
            }
        }
    }
    
    // MARK: - Provider Section
    
    private var providerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("PROVIDER")
                .font(.system(size: 11, weight: .medium))
                .tracking(2)
                .foregroundStyle(textSecondary.opacity(0.6))
            
            HStack(spacing: 10) {
                ForEach(AIProvider.selectableProviders) { provider in
                    ProviderButton(
                        provider: provider,
                        isSelected: selectedProvider == provider,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                        cardColor: cardColor,
                        dividerColor: dividerColor
                    ) {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedProvider = provider
                        }
                        errorMessage = nil
                        showSuccess = false
                    }
                }
            }
        }
    }
    
    // MARK: - Model Section
    
    private var modelSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("MODEL")
                .font(.system(size: 11, weight: .medium))
                .tracking(2)
                .foregroundStyle(textSecondary.opacity(0.6))
            
            Menu {
                ForEach(selectedProvider.availableModels) { model in
                    Button {
                        selectedModelId = model.id
                    } label: {
                        HStack {
                            Text(model.name)
                            if model.isDefault {
                                Text("· Default")
                                    .foregroundStyle(.secondary)
                            }
                            if selectedModelId == model.id {
                                Spacer()
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack {
                    Text(selectedModel?.name ?? "Select a model")
                        .font(.system(size: 14, weight: .regular))
                        .foregroundStyle(textPrimary)
                    
                    Spacer()
                    
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(textSecondary.opacity(0.4))
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(cardColor)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(dividerColor, lineWidth: 1)
                        )
                )
            }
        }
    }
    
    // MARK: - API Key Section
    
    private var apiKeySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("API KEY")
                .font(.system(size: 11, weight: .medium))
                .tracking(2)
                .foregroundStyle(textSecondary.opacity(0.6))
            
            SecureField("Enter your API key", text: $apiKey)
                .font(.system(size: 14, weight: .regular))
                .textFieldStyle(.plain)
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(cardColor)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(dividerColor, lineWidth: 1)
                        )
                )
                .foregroundStyle(textPrimary)
                .onChange(of: apiKey) { _, _ in
                    errorMessage = nil
                    showSuccess = false
                }
            
            Text(apiKeyHint)
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(textSecondary.opacity(0.5))
        }
    }
    
    private var apiKeyHint: String {
        switch selectedProvider {
        case .exa:
            return "Get your API key from dashboard.exa.ai/api-keys"
        case .perplexity:
            return "Get your API key from perplexity.ai/settings/api"
        case .openai:
            return "Get your API key from platform.openai.com"
        case .gemini:
            return "Get your API key from aistudio.google.com"
        case .claude:
            return "Get your API key from console.anthropic.com"
        }
    }
    
    // MARK: - Message Section
    
    @ViewBuilder
    private var messageSection: some View {
        if let error = errorMessage {
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.circle")
                    .font(.system(size: 14, weight: .light))
                    .foregroundStyle(.red.opacity(0.8))
                
                Text(error)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(.red.opacity(0.8))
                
                Spacer()
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.red.opacity(0.08))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Color.red.opacity(0.15), lineWidth: 1)
                    )
            )
        }
        
        if showSuccess {
            HStack(spacing: 10) {
                Image(systemName: "checkmark.circle")
                    .font(.system(size: 14, weight: .light))
                    .foregroundStyle(.green.opacity(0.8))
                
                Text("API key validated successfully")
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(.green.opacity(0.8))
                
                Spacer()
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.green.opacity(0.08))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Color.green.opacity(0.15), lineWidth: 1)
                    )
            )
        }
    }
    
    // MARK: - Save Button
    
    private var saveButton: some View {
        Button {
            Task {
                await validateAndSave()
            }
        } label: {
            HStack(spacing: 10) {
                if isValidating {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: backgroundColor))
                        .scaleEffect(0.8)
                }
                
                Text(isValidating ? "Validating..." : "Save Model")
                    .font(.system(size: 15, weight: .medium))
                    .tracking(0.5)
            }
            .foregroundStyle(canSave ? backgroundColor : textSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(canSave ? textPrimary : cardColor)
            )
        }
        .buttonStyle(.plain)
        .disabled(!canSave || isValidating)
    }
    
    private var canSave: Bool {
        selectedModel != nil && !apiKey.isEmpty
    }
    
    // MARK: - Validation
    
    private func validateAndSave() async {
        guard let model = selectedModel else { return }
        
        isValidating = true
        errorMessage = nil
        showSuccess = false
        
        do {
            try await AIKeyValidator.validate(apiKey: apiKey, provider: selectedProvider)
            
            let config = AIConfiguration(
                provider: selectedProvider,
                model: model,
                isDefault: configManager.configurations.isEmpty
            )
            
            try configManager.addConfiguration(config, apiKey: apiKey)
            
            showSuccess = true
            
            try? await Task.sleep(nanoseconds: 800_000_000)
            dismiss()
            
        } catch let error as AIConfigError {
            errorMessage = error.localizedDescription
        } catch {
            errorMessage = "Failed to validate API key"
        }
        
        isValidating = false
    }
}

// MARK: - Provider Button

private struct ProviderButton: View {
    let provider: AIProvider
    let isSelected: Bool
    let textPrimary: Color
    let textSecondary: Color
    let cardColor: Color
    let dividerColor: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(provider.imageName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24, height: 24)
                    .opacity(isSelected ? 1.0 : 0.5)
                
                Text(provider.displayName)
                    .font(.system(size: 10, weight: .medium))
                    .tracking(0.5)
                    .foregroundStyle(isSelected ? textPrimary : textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(cardColor)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(isSelected ? textPrimary.opacity(0.3) : dividerColor, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    AddAIModelView(configManager: AIConfigurationManager.shared)
}
