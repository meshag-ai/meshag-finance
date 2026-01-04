import Combine
import Foundation
import Security

// MARK: - AI Provider

enum AIProvider: String, Codable, CaseIterable, Identifiable {
    case perplexity = "perplexity"
    case openai = "openai"
    case gemini = "gemini"
    case claude = "claude"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .perplexity: return "Perplexity"
        case .openai: return "OpenAI"
        case .gemini: return "Gemini"
        case .claude: return "Anthropic"
        }
    }
    
    /// Asset image name for the provider
    var imageName: String {
        switch self {
        case .perplexity: return "perplexity"
        case .openai: return "openai"
        case .gemini: return "gemini"
        case .claude: return "anthropic"
        }
    }
    
    var color: String {
        switch self {
        case .perplexity: return "teal"
        case .openai: return "green"
        case .gemini: return "blue"
        case .claude: return "orange"
        }
    }
    
    var availableModels: [AIModel] {
        switch self {
        case .perplexity:
            return [
                AIModel(id: "sonar-pro", name: "Sonar Pro", provider: .perplexity, isDefault: true),
                AIModel(id: "sonar", name: "Sonar", provider: .perplexity),
                AIModel(id: "sonar-reasoning-pro", name: "Sonar Reasoning Pro", provider: .perplexity),
                AIModel(id: "sonar-reasoning", name: "Sonar Reasoning", provider: .perplexity)
            ]
        case .openai:
            return [
                AIModel(id: "gpt-4o", name: "GPT-4o", provider: .openai, isDefault: true),
                AIModel(id: "gpt-4o-mini", name: "GPT-4o Mini", provider: .openai),
                AIModel(id: "gpt-4-turbo", name: "GPT-4 Turbo", provider: .openai),
                AIModel(id: "gpt-3.5-turbo", name: "GPT-3.5 Turbo", provider: .openai)
            ]
        case .gemini:
            return [
                AIModel(id: "gemini-3-pro", name: "Gemini 3 Pro", provider: .gemini, isDefault: true),
                AIModel(id: "gemini-2.0-flash-exp", name: "Gemini 2.0 Flash", provider: .gemini),
                AIModel(id: "gemini-1.5-pro", name: "Gemini 1.5 Pro", provider: .gemini),
                AIModel(id: "gemini-1.5-flash", name: "Gemini 1.5 Flash", provider: .gemini)
            ]
        case .claude:
            return [
                AIModel(id: "claude-sonnet-4-20250514", name: "Claude Sonnet 4", provider: .claude, isDefault: true),
                AIModel(id: "claude-3-5-sonnet-20241022", name: "Claude 3.5 Sonnet", provider: .claude),
                AIModel(id: "claude-3-5-haiku-20241022", name: "Claude 3.5 Haiku", provider: .claude),
                AIModel(id: "claude-3-opus-20240229", name: "Claude 3 Opus", provider: .claude)
            ]
        }
    }
    
    var testEndpoint: String {
        switch self {
        case .perplexity: return "https://api.perplexity.ai/chat/completions"
        case .openai: return "https://api.openai.com/v1/models"
        case .gemini: return "https://generativelanguage.googleapis.com/v1/models"
        case .claude: return "https://api.anthropic.com/v1/messages"
        }
    }
}

// MARK: - AI Model

struct AIModel: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let provider: AIProvider
    var isDefault: Bool = false
}

// MARK: - AI Configuration

struct AIConfiguration: Codable, Identifiable {
    let id: String
    let provider: AIProvider
    let model: AIModel
    let createdAt: Date
    var isDefault: Bool
    
    init(id: String? = nil, provider: AIProvider, model: AIModel, isDefault: Bool = false) {
        self.id = id ?? UUID().uuidString
        self.provider = provider
        self.model = model
        self.createdAt = Date()
        self.isDefault = isDefault
    }
}

// MARK: - AI Configuration Manager

@MainActor
class AIConfigurationManager: ObservableObject {
    static let shared = AIConfigurationManager()
    
    @Published var configurations: [AIConfiguration] = []
    @Published var selectedConfigurationId: String?
    
    private let configurationsKey = "ai_configurations"
    private let selectedConfigKey = "selected_ai_config"
    private let defaultConfigId = "default_perplexity"
    
    init() {
        loadConfigurations()
    }
    
    /// Returns the selected configuration, or the default Perplexity config if none selected
    var selectedConfiguration: AIConfiguration? {
        if let config = configurations.first(where: { $0.id == selectedConfigurationId }) {
            return config
        }
        // Return default Perplexity config if bundled API key exists
        if bundledPerplexityAPIKey != nil {
            return defaultPerplexityConfig
        }
        return nil
    }
    
    var hasConfigurations: Bool {
        !configurations.isEmpty || bundledPerplexityAPIKey != nil
    }
    
    // MARK: - Default Perplexity Config
    
    /// Default Perplexity configuration using bundled API key
    private var defaultPerplexityConfig: AIConfiguration {
        AIConfiguration(
            id: defaultConfigId,
            provider: .perplexity,
            model: AIModel(id: "sonar-pro", name: "Sonar Pro", provider: .perplexity, isDefault: true),
            isDefault: true
        )
    }
    
    /// Reads the bundled Perplexity API key from Secrets.plist
    var bundledPerplexityAPIKey: String? {
        guard let path = Bundle.main.path(forResource: "Secrets", ofType: "plist"),
              let dict = NSDictionary(contentsOfFile: path),
              let apiKey = dict["PERPLEXITY_API_KEY"] as? String,
              !apiKey.isEmpty,
              apiKey != "YOUR_PERPLEXITY_API_KEY_HERE" else {
            return nil
        }
        return apiKey
    }
    
    // MARK: - CRUD Operations
    
    func addConfiguration(_ config: AIConfiguration, apiKey: String) throws {
        // Save API key to keychain
        try AIKeychainHelper.saveAPIKey(apiKey, for: config.id)
        
        // If this is the first config or marked as default, set as selected
        var newConfig = config
        if configurations.isEmpty {
            newConfig.isDefault = true
            selectedConfigurationId = newConfig.id
        }
        
        configurations.append(newConfig)
        saveConfigurations()
    }
    
    func removeConfiguration(_ config: AIConfiguration) {
        // Remove API key from keychain
        try? AIKeychainHelper.deleteAPIKey(for: config.id)
        
        configurations.removeAll { $0.id == config.id }
        
        // If removed config was selected, select the first available
        if selectedConfigurationId == config.id {
            selectedConfigurationId = configurations.first?.id
        }
        
        saveConfigurations()
    }
    
    func setDefault(_ config: AIConfiguration) {
        for i in configurations.indices {
            configurations[i].isDefault = (configurations[i].id == config.id)
        }
        selectedConfigurationId = config.id
        saveConfigurations()
    }
    
    func getAPIKey(for configId: String) -> String? {
        // Check if it's the default config - use bundled key
        if configId == defaultConfigId {
            return bundledPerplexityAPIKey
        }
        // Otherwise, get from keychain
        return try? AIKeychainHelper.getAPIKey(for: configId)
    }
    
    // MARK: - Persistence
    
    private func loadConfigurations() {
        if let data = UserDefaults.standard.data(forKey: configurationsKey),
           let configs = try? JSONDecoder().decode([AIConfiguration].self, from: data) {
            configurations = configs
        }
        selectedConfigurationId = UserDefaults.standard.string(forKey: selectedConfigKey)
        
        // If no selection but has configs, select the default or first
        if selectedConfigurationId == nil, let defaultConfig = configurations.first(where: { $0.isDefault }) ?? configurations.first {
            selectedConfigurationId = defaultConfig.id
        }
    }
    
    private func saveConfigurations() {
        if let data = try? JSONEncoder().encode(configurations) {
            UserDefaults.standard.set(data, forKey: configurationsKey)
        }
        UserDefaults.standard.set(selectedConfigurationId, forKey: selectedConfigKey)
    }
}

// MARK: - AI Keychain Helper

enum AIKeychainHelper {
    private static let service = "com.meshag.ai"
    
    static func saveAPIKey(_ apiKey: String, for configId: String) throws {
        let data = Data(apiKey.utf8)
        
        // Delete existing
        try? deleteAPIKey(for: configId)
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: configId,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw AIConfigError.keychainError("Failed to save API key")
        }
    }
    
    static func getAPIKey(for configId: String) throws -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: configId,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        switch status {
        case errSecSuccess:
            guard let data = result as? Data,
                  let apiKey = String(data: data, encoding: .utf8) else {
                return nil
            }
            return apiKey
        case errSecItemNotFound:
            return nil
        default:
            throw AIConfigError.keychainError("Failed to read API key")
        }
    }
    
    static func deleteAPIKey(for configId: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: configId
        ]
        
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw AIConfigError.keychainError("Failed to delete API key")
        }
    }
}

// MARK: - Errors

enum AIConfigError: LocalizedError {
    case invalidAPIKey
    case networkError(String)
    case keychainError(String)
    
    var errorDescription: String? {
        switch self {
        case .invalidAPIKey:
            return "Invalid API key. Please check and try again."
        case .networkError(let message):
            return message
        case .keychainError(let message):
            return message
        }
    }
}

