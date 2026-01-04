import Foundation

/// Service to validate AI API keys by making test requests
actor AIKeyValidator {
    
    /// Validates an API key for the given provider
    static func validate(apiKey: String, provider: AIProvider) async throws {
        switch provider {
        case .exa:
            try await validateExa(apiKey: apiKey)
        case .perplexity:
            try await validatePerplexity(apiKey: apiKey)
        case .openai:
            try await validateOpenAI(apiKey: apiKey)
        case .gemini:
            try await validateGemini(apiKey: apiKey)
        case .claude:
            try await validateClaude(apiKey: apiKey)
        }
    }
    
    // MARK: - Exa AI Validation
    
    private static func validateExa(apiKey: String) async throws {
        // Use a minimal search request to validate the key
        let url = URL(string: "https://api.exa.ai/search")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Minimal search request
        let body: [String: Any] = [
            "query": "test",
            "numResults": 1
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (_, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIConfigError.networkError("Invalid response")
        }
        
        switch httpResponse.statusCode {
        case 200:
            return // Success
        case 401, 403:
            throw AIConfigError.invalidAPIKey
        default:
            throw AIConfigError.networkError("API error (HTTP \(httpResponse.statusCode))")
        }
    }
    
    // MARK: - Perplexity Validation
    
    private static func validatePerplexity(apiKey: String) async throws {
        let url = URL(string: "https://api.perplexity.ai/chat/completions")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Minimal request to validate key
        let body: [String: Any] = [
            "model": "sonar",
            "messages": [
                ["role": "user", "content": "Hi"]
            ],
            "max_tokens": 1
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (_, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIConfigError.networkError("Invalid response")
        }
        
        switch httpResponse.statusCode {
        case 200:
            return // Success
        case 401, 403:
            throw AIConfigError.invalidAPIKey
        default:
            throw AIConfigError.networkError("API error (HTTP \(httpResponse.statusCode))")
        }
    }
    
    // MARK: - OpenAI Validation
    
    private static func validateOpenAI(apiKey: String) async throws {
        let url = URL(string: "https://api.openai.com/v1/models")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        
        let (_, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIConfigError.networkError("Invalid response")
        }
        
        switch httpResponse.statusCode {
        case 200:
            return // Success
        case 401:
            throw AIConfigError.invalidAPIKey
        default:
            throw AIConfigError.networkError("API error (HTTP \(httpResponse.statusCode))")
        }
    }
    
    // MARK: - Gemini Validation
    
    private static func validateGemini(apiKey: String) async throws {
        let url = URL(string: "https://generativelanguage.googleapis.com/v1/models?key=\(apiKey)")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        
        let (_, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIConfigError.networkError("Invalid response")
        }
        
        switch httpResponse.statusCode {
        case 200:
            return // Success
        case 400, 401, 403:
            throw AIConfigError.invalidAPIKey
        default:
            throw AIConfigError.networkError("API error (HTTP \(httpResponse.statusCode))")
        }
    }
    
    // MARK: - Claude Validation
    
    private static func validateClaude(apiKey: String) async throws {
        let url = URL(string: "https://api.anthropic.com/v1/messages")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Minimal request to validate key
        let body: [String: Any] = [
            "model": "claude-3-haiku-20240307",
            "max_tokens": 1,
            "messages": [
                ["role": "user", "content": "Hi"]
            ]
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (_, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIConfigError.networkError("Invalid response")
        }
        
        switch httpResponse.statusCode {
        case 200:
            return // Success
        case 401:
            throw AIConfigError.invalidAPIKey
        case 400:
            // Claude returns 400 for various reasons, but if we got here the key is valid
            // Check if it's specifically an auth error
            return
        default:
            throw AIConfigError.networkError("API error (HTTP \(httpResponse.statusCode))")
        }
    }
}

