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
    
    private let backgroundColor = Color(red: 0.06, green: 0.10, blue: 0.17)
    private let cardColor = Color(red: 0.09, green: 0.13, blue: 0.20)
    
    private var selectedModel: AIModel? {
        selectedProvider.availableModels.first { $0.id == selectedModelId }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                // Provider Selection
                providerSection
                
                // Model Dropdown
                modelDropdown
                
                // API Key Input
                apiKeySection
                
                // Error/Success Messages
                messageSection
                
                // Save Button - right after the form
                saveButton
                    .padding(.top, 8)
                
                Spacer()
            }
            .padding()
            .background(backgroundColor)
            .navigationTitle("Add AI Model")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarBackground(backgroundColor, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundStyle(.white.opacity(0.7))
                }
            }
        }
        .preferredColorScheme(.dark)
        .onChange(of: selectedProvider) { _, newProvider in
            // Select the default model for this provider
            if let defaultModel = newProvider.availableModels.first(where: { $0.isDefault }) ?? newProvider.availableModels.first {
                selectedModelId = defaultModel.id
            }
        }
    }
    
    // MARK: - Provider Section
    
    private var providerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Provider")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white.opacity(0.7))
            
            HStack(spacing: 12) {
                ForEach(AIProvider.allCases) { provider in
                    ProviderButton(
                        provider: provider,
                        isSelected: selectedProvider == provider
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
    
    // MARK: - Model Dropdown
    
    private var modelDropdown: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Model")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white.opacity(0.7))
            
            Menu {
                ForEach(selectedProvider.availableModels) { model in
                    Button {
                        selectedModelId = model.id
                    } label: {
                        HStack {
                            Text(model.name)
                            if model.isDefault {
                                Text("(Default)")
                                    .foregroundStyle(.secondary)
                            }
                            if selectedModelId == model.id {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack {
                    Text(selectedModel?.name ?? "Select a model")
                        .foregroundStyle(.white)
                    
                    Spacer()
                    
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.5))
                }
                .padding()
                .background(cardColor)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
    }
    
    // MARK: - API Key Section
    
    private var apiKeySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("API Key")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white.opacity(0.7))
            
            SecureField("Enter your API key", text: $apiKey)
                .textFieldStyle(.plain)
                .padding()
                .background(cardColor)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .foregroundStyle(.white)
                .onChange(of: apiKey) { _, _ in
                    errorMessage = nil
                    showSuccess = false
                }
            
            Text(apiKeyHint)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.5))
        }
    }
    
    private var apiKeyHint: String {
        switch selectedProvider {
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
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.red)
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(Color.red.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        
        if showSuccess {
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                Text("API key validated successfully!")
                    .font(.footnote)
                    .foregroundStyle(.green)
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(Color.green.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }
    
    // MARK: - Save Button
    
    private var saveButton: some View {
        Button {
            Task {
                await validateAndSave()
            }
        } label: {
            HStack {
                if isValidating {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(0.8)
                } else {
                    Image(systemName: "checkmark.circle.fill")
                }
                Text(isValidating ? "Validating..." : "Save Model")
                    .fontWeight(.semibold)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(canSave ? Color.blue : Color.gray.opacity(0.5))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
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
            // Validate API key
            try await AIKeyValidator.validate(apiKey: apiKey, provider: selectedProvider)
            
            // Create configuration
            let config = AIConfiguration(
                provider: selectedProvider,
                model: model,
                isDefault: configManager.configurations.isEmpty
            )
            
            // Save configuration with API key
            try configManager.addConfiguration(config, apiKey: apiKey)
            
            showSuccess = true
            
            // Dismiss after brief delay
            try? await Task.sleep(nanoseconds: 800_000_000)
            dismiss()
            
        } catch let error as AIConfigError {
            errorMessage = error.localizedDescription
        } catch {
            errorMessage = "Failed to validate API key. Please check your internet connection."
        }
        
        isValidating = false
    }
}

// MARK: - Provider Button

private struct ProviderButton: View {
    let provider: AIProvider
    let isSelected: Bool
    let action: () -> Void
    
    private let cardColor = Color(red: 0.09, green: 0.13, blue: 0.20)
    
    private var providerColor: Color {
        switch provider {
        case .perplexity: return .teal
        case .openai: return .green
        case .gemini: return .blue
        case .claude: return .orange
        }
    }
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(provider.imageName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 28, height: 28)
                
                Text(provider.displayName)
                    .font(.caption)
                    .foregroundStyle(isSelected ? .white : .white.opacity(0.6))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(isSelected ? providerColor.opacity(0.2) : cardColor)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? providerColor : Color.clear, lineWidth: 2)
            )
        }
    }
}

#Preview {
    AddAIModelView(configManager: AIConfigurationManager.shared)
}
