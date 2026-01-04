import Foundation

/// Service for conducting AI-powered deep research on portfolio holdings
actor AIResearchService {
    
    // MARK: - Research Methods
    
    /// Conducts deep research on holdings using the configured AI provider
    func conductResearch(
        holdings: [Holding],
        provider: AIProvider,
        model: AIModel,
        apiKey: String
    ) async throws -> PortfolioResearch {
        
        // Prepare holdings for research
        let holdingsForResearch = holdings.map { holding in
            HoldingForResearch(
                symbol: holding.tradingSymbol,
                name: holding.name,
                exchange: holding.exchange,
                quantity: holding.quantityDisplay,
                currentValue: holding.currentValue,
                pnlPercent: holding.pnlPercent
            )
        }
        
        // Build the research prompt
        let prompt = buildResearchPrompt(holdings: holdingsForResearch)
        
        // Call appropriate AI API
        let response: String
        switch provider {
        case .perplexity:
            response = try await callPerplexityAPI(prompt: prompt, model: model.id, apiKey: apiKey)
        case .gemini:
            response = try await callGeminiAPI(prompt: prompt, model: model.id, apiKey: apiKey)
        case .openai:
            response = try await callOpenAIAPI(prompt: prompt, model: model.id, apiKey: apiKey)
        case .claude:
            response = try await callClaudeAPI(prompt: prompt, model: model.id, apiKey: apiKey)
        }
        
        // Parse the response into structured insights
        let research = try parseResearchResponse(response, holdings: holdings, provider: provider, model: model)
        
        return research
    }
    
    // MARK: - Prompt Building
    
    private func buildResearchPrompt(holdings: [HoldingForResearch]) -> String {
        let holdingsList = holdings.map { h in
            "- \(h.name) (\(h.symbol)) on \(h.exchange): \(h.quantity), Current Value: ₹\(String(format: "%.2f", h.currentValue)), P&L: \(String(format: "%.2f", h.pnlPercent))%"
        }.joined(separator: "\n")
        
        return """
        You are a financial research analyst. Analyze the following stock/mutual fund holdings and provide insights based on current market news and events.

        **Holdings to analyze:**
        \(holdingsList)

        **Instructions:**
        1. For each holding, research current news, market events, and company announcements
        2. Determine if the news impact is POSITIVE, NEGATIVE, or NEUTRAL
        3. Provide an impact score from -100 (very negative) to +100 (very positive)
        4. Summarize key news affecting each holding
        5. Provide 4 actionable suggestions for the overall portfolio

        **Respond in this exact JSON format:**
        ```json
        {
            "overallSummary": "Brief market overview and portfolio impact summary",
            "marketSentiment": "bullish|bearish|neutral",
            "insights": [
                {
                    "tradingSymbol": "SYMBOL",
                    "holdingName": "Full Name",
                    "holdingValue": 50000.00,
                    "impact": "positive|negative|neutral",
                    "impactScore": 50,
                    "summary": "Brief analysis of the holding",
                    "newsHighlights": [
                        {
                            "headline": "News headline",
                            "source": "Source name",
                            "url": "https://example.com/news-article",
                            "sentiment": "positive|negative|neutral"
                        }
                    ],
                    "recommendation": "Brief recommendation"
                }
            ],
            "suggestions": [
                {
                    "title": "Short actionable title",
                    "shortDescription": "One line summary of the suggestion",
                    "detailedAnalysis": "Detailed 2-3 paragraph analysis explaining the suggestion with reasoning",
                    "actionType": "buy|sell|hold|rebalance|watchlist",
                    "relatedHoldings": ["Holding Name 1", "Holding Name 2"],
                    "sources": [
                        {
                            "headline": "Source article title",
                            "source": "Source name",
                            "url": "https://example.com/article",
                            "sentiment": "neutral"
                        }
                    ],
                    "priority": 1
                }
            ]
        }
        ```

        IMPORTANT: 
        - Include actual URL links for each news article
        - ONLY include webpage or PDF links - NO video links (YouTube, Vimeo, etc.)
        - Provide exactly 4 suggestions with priority 1-4 (1 being most important)
        - holdingValue should match the Current Value from the holdings list
        - Focus on recent news from the last 24-48 hours
        """
    }
    
    // MARK: - Perplexity API (with web search)
    
    private func callPerplexityAPI(prompt: String, model: String, apiKey: String) async throws -> String {
        let url = URL(string: "https://api.perplexity.ai/chat/completions")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "model": model,
            "messages": [
                ["role": "system", "content": "You are a financial research analyst. Provide accurate, up-to-date market analysis based on current news."],
                ["role": "user", "content": prompt]
            ],
            "temperature": 0.7,
            "max_tokens": 4096,
            "return_citations": true,
            "search_recency_filter": "day" // Focus on recent news
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw ResearchError.apiError("Perplexity API error")
        }
        
        if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
           let choices = json["choices"] as? [[String: Any]],
           let message = choices.first?["message"] as? [String: Any],
           let content = message["content"] as? String {
            return content
        }
        
        throw ResearchError.parseError("Failed to parse Perplexity response")
    }
    
    // MARK: - Gemini API
    
    private func callGeminiAPI(prompt: String, model: String, apiKey: String) async throws -> String {
        let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent?key=\(apiKey)")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "contents": [
                [
                    "parts": [
                        ["text": prompt]
                    ]
                ]
            ],
            "generationConfig": [
                "temperature": 0.7,
                "maxOutputTokens": 8192
            ],
            "safetySettings": [
                ["category": "HARM_CATEGORY_HARASSMENT", "threshold": "BLOCK_NONE"],
                ["category": "HARM_CATEGORY_HATE_SPEECH", "threshold": "BLOCK_NONE"],
                ["category": "HARM_CATEGORY_SEXUALLY_EXPLICIT", "threshold": "BLOCK_NONE"],
                ["category": "HARM_CATEGORY_DANGEROUS_CONTENT", "threshold": "BLOCK_NONE"]
            ]
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw ResearchError.apiError("Gemini API error")
        }
        
        // Parse Gemini response
        if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
           let candidates = json["candidates"] as? [[String: Any]],
           let content = candidates.first?["content"] as? [String: Any],
           let parts = content["parts"] as? [[String: Any]],
           let text = parts.first?["text"] as? String {
            return text
        }
        
        throw ResearchError.parseError("Failed to parse Gemini response")
    }
    
    // MARK: - OpenAI API
    
    private func callOpenAIAPI(prompt: String, model: String, apiKey: String) async throws -> String {
        let url = URL(string: "https://api.openai.com/v1/chat/completions")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "model": model,
            "messages": [
                ["role": "system", "content": "You are a financial research analyst providing portfolio insights based on current market news."],
                ["role": "user", "content": prompt]
            ],
            "temperature": 0.7,
            "max_tokens": 4096
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw ResearchError.apiError("OpenAI API error")
        }
        
        if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
           let choices = json["choices"] as? [[String: Any]],
           let message = choices.first?["message"] as? [String: Any],
           let content = message["content"] as? String {
            return content
        }
        
        throw ResearchError.parseError("Failed to parse OpenAI response")
    }
    
    // MARK: - Claude API
    
    private func callClaudeAPI(prompt: String, model: String, apiKey: String) async throws -> String {
        let url = URL(string: "https://api.anthropic.com/v1/messages")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "model": model,
            "max_tokens": 4096,
            "messages": [
                ["role": "user", "content": prompt]
            ]
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw ResearchError.apiError("Claude API error")
        }
        
        if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
           let content = json["content"] as? [[String: Any]],
           let text = content.first?["text"] as? String {
            return text
        }
        
        throw ResearchError.parseError("Failed to parse Claude response")
    }
    
    // MARK: - Response Parsing
    
    private func parseResearchResponse(_ response: String, holdings: [Holding], provider: AIProvider, model: AIModel) throws -> PortfolioResearch {
        // Extract JSON from response (may be wrapped in markdown code blocks)
        var jsonString = response
        if let jsonStart = response.range(of: "```json"),
           let jsonEnd = response.range(of: "```", range: jsonStart.upperBound..<response.endIndex) {
            jsonString = String(response[jsonStart.upperBound..<jsonEnd.lowerBound])
        } else if let jsonStart = response.range(of: "{"),
                  let jsonEnd = response.range(of: "}", options: .backwards) {
            jsonString = String(response[jsonStart.lowerBound...jsonEnd.lowerBound])
        }
        
        guard let jsonData = jsonString.trimmingCharacters(in: .whitespacesAndNewlines).data(using: .utf8) else {
            throw ResearchError.parseError("Invalid JSON string")
        }
        
        do {
            let parsed = try JSONDecoder().decode(ParsedResearchResponse.self, from: jsonData)
            
            // Map insights
            let insights = parsed.insights.map { insight in
                HoldingInsight(
                    id: UUID().uuidString,
                    tradingSymbol: insight.tradingSymbol,
                    holdingName: insight.holdingName,
                    holdingValue: insight.holdingValue ?? 0,
                    impact: HoldingInsight.ImpactType(rawValue: insight.impact) ?? .neutral,
                    impactScore: insight.impactScore,
                    summary: insight.summary,
                    newsHighlights: insight.newsHighlights.map { news in
                        NewsHighlight(
                            headline: news.headline,
                            source: news.source,
                            url: news.url,
                            sentiment: news.sentiment
                        )
                    },
                    recommendation: insight.recommendation
                )
            }
            
            // Map suggestions
            let suggestions = (parsed.suggestions ?? []).map { suggestion in
                Suggestion(
                    title: suggestion.title,
                    shortDescription: suggestion.shortDescription,
                    detailedAnalysis: suggestion.detailedAnalysis,
                    actionType: Suggestion.ActionType(rawValue: suggestion.actionType) ?? .hold,
                    relatedHoldings: suggestion.relatedHoldings ?? [],
                    sources: (suggestion.sources ?? []).map { source in
                        NewsHighlight(
                            headline: source.headline,
                            source: source.source,
                            url: source.url,
                            sentiment: source.sentiment
                        )
                    },
                    priority: suggestion.priority
                )
            }
            
            return PortfolioResearch(
                status: .completed,
                insights: insights,
                suggestions: suggestions,
                overallSummary: parsed.overallSummary,
                marketSentiment: parsed.marketSentiment,
                aiProvider: provider.rawValue,
                aiModel: model.id
            )
        } catch {
            #if DEBUG
            print("JSON parsing error: \(error)")
            #endif
            throw ResearchError.parseError("Failed to parse research response: \(error.localizedDescription)")
        }
    }
}

// MARK: - Parsed Response Models

private struct ParsedResearchResponse: Codable {
    let overallSummary: String
    let marketSentiment: String
    let insights: [ParsedInsight]
    let suggestions: [ParsedSuggestion]?
}

private struct ParsedInsight: Codable {
    let tradingSymbol: String
    let holdingName: String
    let holdingValue: Double?
    let impact: String
    let impactScore: Int
    let summary: String
    let newsHighlights: [ParsedNewsHighlight]
    let recommendation: String?
}

private struct ParsedNewsHighlight: Codable {
    let headline: String
    let source: String?
    let url: String?
    let sentiment: String
}

private struct ParsedSuggestion: Codable {
    let title: String
    let shortDescription: String
    let detailedAnalysis: String
    let actionType: String
    let relatedHoldings: [String]?
    let sources: [ParsedNewsHighlight]?
    let priority: Int
}

// MARK: - Errors

enum ResearchError: LocalizedError {
    case apiError(String)
    case parseError(String)
    case noAPIKey
    case noHoldings
    
    var errorDescription: String? {
        switch self {
        case .apiError(let message): return message
        case .parseError(let message): return message
        case .noAPIKey: return "No AI API key configured. Please add an AI model in Settings."
        case .noHoldings: return "No holdings to research."
        }
    }
}

