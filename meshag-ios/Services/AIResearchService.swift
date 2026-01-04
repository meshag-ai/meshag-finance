import Foundation

/// Service for conducting AI-powered deep research on portfolio holdings
actor AIResearchService {
    
    // MARK: - Properties
    
    /// URLSession with extended timeout for deep research (5 minutes)
    private let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 300 // 5 minutes
        config.timeoutIntervalForResource = 600 // 10 minutes
        config.waitsForConnectivity = true
        return URLSession(configuration: config)
    }()
    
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
        case .exa:
            // Exa uses structured output schema - returns pre-parsed JSON
            return try await callExaAPI(holdings: holdingsForResearch, model: model.id, apiKey: apiKey, provider: provider, aiModel: model)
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
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw ResearchError.apiError("Perplexity API: Invalid response")
        }
        
        if httpResponse.statusCode != 200 {
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let error = json["error"] as? [String: Any],
               let message = error["message"] as? String {
                throw ResearchError.apiError("Perplexity: \(message)")
            }
            throw ResearchError.apiError("Perplexity API error: HTTP \(httpResponse.statusCode)")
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
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw ResearchError.apiError("Gemini API: Invalid response")
        }
        
        // Check for errors
        if httpResponse.statusCode != 200 {
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let error = json["error"] as? [String: Any],
               let message = error["message"] as? String {
                throw ResearchError.apiError("Gemini API: \(message)")
            }
            throw ResearchError.apiError("Gemini API error: HTTP \(httpResponse.statusCode)")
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
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw ResearchError.apiError("OpenAI API: Invalid response")
        }
        
        if httpResponse.statusCode != 200 {
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let error = json["error"] as? [String: Any],
               let message = error["message"] as? String {
                throw ResearchError.apiError("OpenAI: \(message)")
            }
            throw ResearchError.apiError("OpenAI API error: HTTP \(httpResponse.statusCode)")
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
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw ResearchError.apiError("Claude API: Invalid response")
        }
        
        if httpResponse.statusCode != 200 {
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let error = json["error"] as? [String: Any],
               let message = error["message"] as? String {
                throw ResearchError.apiError("Claude: \(message)")
            }
            throw ResearchError.apiError("Claude API error: HTTP \(httpResponse.statusCode)")
        }
        
        if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
           let content = json["content"] as? [[String: Any]],
           let text = content.first?["text"] as? String {
            return text
        }
        
        throw ResearchError.parseError("Failed to parse Claude response")
    }
    
    // MARK: - Exa AI API (Async with Polling)
    
    private func callExaAPI(
        holdings: [HoldingForResearch],
        model: String,
        apiKey: String,
        provider: AIProvider,
        aiModel: AIModel
    ) async throws -> PortfolioResearch {
        
        // Build the output schema for structured response
        let outputSchema = buildExaOutputSchema()
        
        // Build research instructions
        let instructions = buildExaInstructions(holdings: holdings)
        
        // Step 1: Create research task
        let researchId = try await createExaResearch(
            instructions: instructions,
            model: model,
            outputSchema: outputSchema,
            apiKey: apiKey
        )
        
        #if DEBUG
        print("Exa research created with ID: \(researchId)")
        #endif
        
        // Save the job ID for recovery if app is closed
        await MainActor.run {
            ResearchManager.shared.savePendingExaJob(
                researchId: researchId,
                provider: provider,
                model: aiModel,
                apiKey: apiKey
            )
        }
        
        // Step 2: Poll for completion
        return try await pollExaResearch(
            researchId: researchId,
            apiKey: apiKey,
            provider: provider,
            aiModel: aiModel
        )
    }
    
    /// Resumes polling for an existing Exa research job
    func resumeExaResearch(
        researchId: String,
        apiKey: String,
        provider: AIProvider,
        model: AIModel
    ) async throws -> PortfolioResearch {
        #if DEBUG
        print("Resuming Exa research: \(researchId)")
        #endif
        
        return try await pollExaResearch(
            researchId: researchId,
            apiKey: apiKey,
            provider: provider,
            aiModel: model
        )
    }
    
    /// Polls Exa research until completion
    private func pollExaResearch(
        researchId: String,
        apiKey: String,
        provider: AIProvider,
        aiModel: AIModel
    ) async throws -> PortfolioResearch {
        // Poll for completion (max 10 minutes with 5 second intervals)
        let maxAttempts = 120
        let pollInterval: UInt64 = 5_000_000_000 // 5 seconds in nanoseconds
        
        for attempt in 0..<maxAttempts {
            try await Task.sleep(nanoseconds: pollInterval)
            
            let status = try await getExaResearchStatus(researchId: researchId, apiKey: apiKey)
            
            #if DEBUG
            print("Exa research status (\(attempt + 1)/\(maxAttempts)): \(status.status)")
            #endif
            
            switch status.status {
            case "completed":
                // Clear the pending job since it's done
                await MainActor.run {
                    ResearchManager.shared.clearPendingExaJob()
                }
                // Parse the structured output
                return try parseExaResponse(status, provider: provider, aiModel: aiModel)
                
            case "failed":
                await MainActor.run {
                    ResearchManager.shared.clearPendingExaJob()
                }
                throw ResearchError.apiError("Exa: \(status.error ?? "Research failed")")
                
            case "canceled":
                await MainActor.run {
                    ResearchManager.shared.clearPendingExaJob()
                }
                throw ResearchError.apiError("Exa: Research was canceled")
                
            case "pending", "running":
                continue // Keep polling
                
            default:
                continue
            }
        }
        
        await MainActor.run {
            ResearchManager.shared.clearPendingExaJob()
        }
        throw ResearchError.apiError("Exa: Research timed out after 10 minutes")
    }
    
    private func buildExaOutputSchema() -> [String: Any] {
        // Flattened schema to stay within Exa's 5-level depth limit
        // newsHighlights and sources are now string arrays in format: "headline|source|url|sentiment"
        return [
            "type": "object",
            "properties": [
                "overallSummary": ["type": "string", "description": "Brief market overview and portfolio impact summary"],
                "marketSentiment": ["type": "string", "enum": ["bullish", "bearish", "neutral"]],
                "insights": [
                    "type": "array",
                    "items": [
                        "type": "object",
                        "properties": [
                            "tradingSymbol": ["type": "string"],
                            "holdingName": ["type": "string"],
                            "holdingValue": ["type": "number"],
                            "impact": ["type": "string", "enum": ["positive", "negative", "neutral"]],
                            "impactScore": ["type": "integer", "minimum": -100, "maximum": 100],
                            "summary": ["type": "string"],
                            "newsHighlights": [
                                "type": "array",
                                "items": ["type": "string"],
                                "description": "Array of news items in format: headline|source|url|sentiment"
                            ],
                            "recommendation": ["type": "string"]
                        ],
                        "required": ["tradingSymbol", "holdingName", "impact", "impactScore", "summary"]
                    ]
                ],
                "suggestions": [
                    "type": "array",
                    "items": [
                        "type": "object",
                        "properties": [
                            "title": ["type": "string"],
                            "shortDescription": ["type": "string"],
                            "detailedAnalysis": ["type": "string"],
                            "actionType": ["type": "string", "enum": ["buy", "sell", "hold", "rebalance", "watchlist"]],
                            "relatedHoldings": ["type": "array", "items": ["type": "string"]],
                            "sourceUrls": [
                                "type": "array",
                                "items": ["type": "string"],
                                "description": "Array of source items in format: headline|source|url|sentiment"
                            ],
                            "priority": ["type": "integer", "minimum": 1, "maximum": 4]
                        ],
                        "required": ["title", "shortDescription", "actionType", "priority"]
                    ],
                    "maxItems": 4
                ]
            ],
            "required": ["overallSummary", "marketSentiment", "insights", "suggestions"]
        ]
    }
    
    private func buildExaInstructions(holdings: [HoldingForResearch]) -> String {
        let holdingsList = holdings.map { h in
            "- \(h.name) (\(h.symbol)) on \(h.exchange): \(h.quantity), Current Value: ₹\(String(format: "%.2f", h.currentValue)), P&L: \(String(format: "%.2f", h.pnlPercent))%"
        }.joined(separator: "\n")
        
        return """
        Research the following Indian stock/mutual fund holdings and provide comprehensive market analysis.

        **Holdings to analyze:**
        \(holdingsList)

        **Research Tasks:**
        1. For each holding, search for recent news (last 24-48 hours), market events, and company announcements
        2. Analyze how current events impact each holding positively, negatively, or neutrally
        3. Assign an impact score from -100 (very negative) to +100 (very positive)
        4. Include source URLs for each news item (only webpage/PDF links, no videos)
        5. Provide 4 actionable portfolio suggestions with priorities 1-4

        **IMPORTANT FORMAT for newsHighlights and sourceUrls:**
        Each news item must be a single string in this pipe-separated format:
        "headline text|source name|https://url.com|positive"
        
        Example newsHighlights array:
        ["HDFC Bank Q3 results beat estimates|Economic Times|https://economictimes.com/article123|positive", "RBI policy unchanged|Mint|https://livemint.com/rbi|neutral"]

        Focus on:
        - Quarterly results and earnings
        - Regulatory changes affecting sectors
        - Market trends and sector movements
        - Company-specific news and announcements
        - Macroeconomic factors affecting Indian markets

        Ensure holdingValue matches the Current Value provided for each holding.
        """
    }
    
    private func createExaResearch(
        instructions: String,
        model: String,
        outputSchema: [String: Any],
        apiKey: String
    ) async throws -> String {
        let url = URL(string: "https://api.exa.ai/research/v1")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Build request body - outputSchema is optional but helps with structured output
        var body: [String: Any] = [
            "model": model,
            "instructions": instructions
        ]
        
        // Only add outputSchema if it's not empty (can be disabled for debugging)
        if !outputSchema.isEmpty {
            body["outputSchema"] = outputSchema
        }
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        #if DEBUG
        print("Exa Request Model: \(model)")
        print("Exa Instructions length: \(instructions.count) chars")
        if let bodyString = String(data: request.httpBody!, encoding: .utf8) {
            print("Exa Request Body (first 500 chars): \(bodyString.prefix(500))")
        }
        #endif
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw ResearchError.apiError("Exa API: Invalid response")
        }
        
        if httpResponse.statusCode != 201 && httpResponse.statusCode != 200 {
            #if DEBUG
            if let responseString = String(data: data, encoding: .utf8) {
                print("Exa API Error Response: \(responseString)")
            }
            #endif
            
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                // Check for error message in various formats
                if let error = json["error"] as? String {
                    throw ResearchError.apiError("Exa: \(error)")
                }
                if let message = json["message"] as? String {
                    throw ResearchError.apiError("Exa: \(message)")
                }
                if let errors = json["errors"] as? [[String: Any]],
                   let firstError = errors.first,
                   let msg = firstError["message"] as? String {
                    throw ResearchError.apiError("Exa: \(msg)")
                }
            }
            throw ResearchError.apiError("Exa API error: HTTP \(httpResponse.statusCode)")
        }
        
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let researchId = json["researchId"] as? String else {
            throw ResearchError.parseError("Failed to get Exa research ID")
        }
        
        return researchId
    }
    
    private func getExaResearchStatus(researchId: String, apiKey: String) async throws -> ExaResearchStatus {
        let url = URL(string: "https://api.exa.ai/research/v1/\(researchId)")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw ResearchError.apiError("Exa: Failed to get research status")
        }
        
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
        
        return ExaResearchStatus(
            status: json["status"] as? String ?? "unknown",
            output: json["output"] as? [String: Any],
            error: json["error"] as? String
        )
    }
    
    private func parseExaResponse(_ status: ExaResearchStatus, provider: AIProvider, aiModel: AIModel) throws -> PortfolioResearch {
        guard let output = status.output else {
            throw ResearchError.parseError("Exa: No output in completed research")
        }
        
        #if DEBUG
        print("Exa output keys: \(output.keys)")
        if let content = output["content"] as? String {
            print("Exa content (first 1000 chars): \(content.prefix(1000))")
        }
        #endif
        
        // Check for pre-parsed JSON (from outputSchema)
        if let parsed = output["parsed"] as? [String: Any] {
            return try mapExaParsedResponse(parsed, provider: provider, aiModel: aiModel)
        }
        
        // Fallback to content string - could be JSON or markdown
        if let content = output["content"] as? String {
            // Try to extract JSON from markdown (might be wrapped in ```json blocks)
            var jsonString = content
            
            // Try to find JSON in markdown code block
            if let jsonStart = content.range(of: "```json"),
               let jsonEnd = content.range(of: "```", range: jsonStart.upperBound..<content.endIndex) {
                jsonString = String(content[jsonStart.upperBound..<jsonEnd.lowerBound])
            } else if let jsonStart = content.range(of: "{"),
                      let jsonEnd = content.range(of: "}", options: .backwards) {
                // Try to extract raw JSON
                jsonString = String(content[jsonStart.lowerBound...jsonEnd.lowerBound])
            }
            
            // Try to parse as JSON
            if let data = jsonString.trimmingCharacters(in: .whitespacesAndNewlines).data(using: .utf8),
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                return try mapExaParsedResponse(json, provider: provider, aiModel: aiModel)
            }
            
            // If not JSON, create a basic response from the markdown content
            #if DEBUG
            print("Exa returned markdown, creating basic response")
            #endif
            return createBasicResponseFromMarkdown(content, provider: provider, aiModel: aiModel)
        }
        
        throw ResearchError.parseError("Exa: Invalid output format")
    }
    
    /// Creates a basic PortfolioResearch from markdown content when JSON parsing fails
    private func createBasicResponseFromMarkdown(_ content: String, provider: AIProvider, aiModel: AIModel) -> PortfolioResearch {
        return PortfolioResearch(
            status: .completed,
            insights: [],
            suggestions: [],
            overallSummary: content.prefix(2000).description,
            marketSentiment: "neutral",
            aiProvider: provider.rawValue,
            aiModel: aiModel.id
        )
    }
    
    private func mapExaParsedResponse(_ json: [String: Any], provider: AIProvider, aiModel: AIModel) throws -> PortfolioResearch {
        let overallSummary = json["overallSummary"] as? String ?? "Research completed"
        let marketSentiment = json["marketSentiment"] as? String ?? "neutral"
        
        // Map insights
        let insightsArray = json["insights"] as? [[String: Any]] ?? []
        let insights = insightsArray.map { insight -> HoldingInsight in
            // Parse flattened newsHighlights format: "headline|source|url|sentiment"
            let newsHighlights: [NewsHighlight]
            if let newsStrings = insight["newsHighlights"] as? [String] {
                newsHighlights = newsStrings.compactMap { parseNewsHighlightString($0) }
            } else if let newsObjects = insight["newsHighlights"] as? [[String: Any]] {
                // Fallback for object format (backward compatibility)
                newsHighlights = newsObjects.map { news in
                    NewsHighlight(
                        headline: news["headline"] as? String ?? "News",
                        source: news["source"] as? String,
                        url: news["url"] as? String,
                        sentiment: news["sentiment"] as? String ?? "neutral"
                    )
                }
            } else {
                newsHighlights = []
            }
            
            return HoldingInsight(
                id: UUID().uuidString,
                tradingSymbol: insight["tradingSymbol"] as? String ?? "",
                holdingName: insight["holdingName"] as? String ?? "",
                holdingValue: insight["holdingValue"] as? Double ?? 0,
                impact: HoldingInsight.ImpactType(rawValue: insight["impact"] as? String ?? "neutral") ?? .neutral,
                impactScore: insight["impactScore"] as? Int ?? 0,
                summary: insight["summary"] as? String ?? "",
                newsHighlights: newsHighlights,
                recommendation: insight["recommendation"] as? String
            )
        }
        
        // Map suggestions
        let suggestionsArray = json["suggestions"] as? [[String: Any]] ?? []
        let suggestions = suggestionsArray.map { suggestion -> Suggestion in
            // Parse flattened sourceUrls format: "headline|source|url|sentiment"
            let sources: [NewsHighlight]
            if let sourceStrings = suggestion["sourceUrls"] as? [String] {
                sources = sourceStrings.compactMap { parseNewsHighlightString($0) }
            } else if let sourceStrings = suggestion["sources"] as? [String] {
                // Alternative field name
                sources = sourceStrings.compactMap { parseNewsHighlightString($0) }
            } else if let sourceObjects = suggestion["sources"] as? [[String: Any]] {
                // Fallback for object format (backward compatibility)
                sources = sourceObjects.map { source in
                    NewsHighlight(
                        headline: source["headline"] as? String ?? "",
                        source: source["source"] as? String,
                        url: source["url"] as? String,
                        sentiment: source["sentiment"] as? String ?? "neutral"
                    )
                }
            } else {
                sources = []
            }
            
            return Suggestion(
                title: suggestion["title"] as? String ?? "",
                shortDescription: suggestion["shortDescription"] as? String ?? "",
                detailedAnalysis: suggestion["detailedAnalysis"] as? String ?? "",
                actionType: Suggestion.ActionType(rawValue: suggestion["actionType"] as? String ?? "hold") ?? .hold,
                relatedHoldings: suggestion["relatedHoldings"] as? [String] ?? [],
                sources: sources,
                priority: suggestion["priority"] as? Int ?? 5
            )
        }
        
        return PortfolioResearch(
            status: .completed,
            insights: insights,
            suggestions: suggestions,
            overallSummary: overallSummary,
            marketSentiment: marketSentiment,
            aiProvider: provider.rawValue,
            aiModel: aiModel.id
        )
    }
    
    /// Parses a pipe-separated string into NewsHighlight
    /// Format: "headline|source|url|sentiment"
    private func parseNewsHighlightString(_ string: String) -> NewsHighlight? {
        let components = string.components(separatedBy: "|")
        guard !components.isEmpty else { return nil }
        
        let headline = components[0].trimmingCharacters(in: .whitespaces)
        let source = components.count > 1 ? components[1].trimmingCharacters(in: .whitespaces) : nil
        let url = components.count > 2 ? components[2].trimmingCharacters(in: .whitespaces) : nil
        let sentiment = components.count > 3 ? components[3].trimmingCharacters(in: .whitespaces) : "neutral"
        
        return NewsHighlight(
            headline: headline,
            source: source.flatMap { $0.isEmpty ? nil : $0 },
            url: url.flatMap { $0.isEmpty ? nil : $0 },
            sentiment: sentiment
        )
    }
    
    // MARK: - Response Parsing
    
    private func parseResearchResponse(_ response: String, holdings: [Holding], provider: AIProvider, model: AIModel) throws -> PortfolioResearch {
        #if DEBUG
        print("=== AI Response Start ===")
        print(response.prefix(2000))
        print("=== AI Response End ===")
        #endif
        
        // Remove <think>...</think> blocks that some models include
        var cleanedResponse = response
        while let thinkStart = cleanedResponse.range(of: "<think>"),
              let thinkEnd = cleanedResponse.range(of: "</think>", range: thinkStart.upperBound..<cleanedResponse.endIndex) {
            cleanedResponse.removeSubrange(thinkStart.lowerBound...thinkEnd.upperBound)
        }
        
        // Also handle unclosed think tags (just remove from <think> to end if no closing tag)
        if let thinkStart = cleanedResponse.range(of: "<think>") {
            // Check if there's content after that looks like JSON
            if let jsonStart = cleanedResponse.range(of: "{", range: thinkStart.upperBound..<cleanedResponse.endIndex) {
                cleanedResponse = String(cleanedResponse[jsonStart.lowerBound...])
            }
        }
        
        cleanedResponse = cleanedResponse.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Extract JSON from response (may be wrapped in markdown code blocks)
        var jsonString = cleanedResponse
        
        // Try to find JSON in markdown code block first
        if let jsonStart = cleanedResponse.range(of: "```json"),
           let jsonEnd = cleanedResponse.range(of: "```", range: jsonStart.upperBound..<cleanedResponse.endIndex) {
            jsonString = String(cleanedResponse[jsonStart.upperBound..<jsonEnd.lowerBound])
        } else if let jsonStart = cleanedResponse.range(of: "```\n{"),
                  let jsonEnd = cleanedResponse.range(of: "}\n```", options: .backwards) {
            // Handle case where json isn't labeled
            jsonString = String(cleanedResponse[cleanedResponse.index(jsonStart.lowerBound, offsetBy: 4)...jsonEnd.lowerBound])
        } else if let jsonStart = cleanedResponse.range(of: "{"),
                  let jsonEnd = cleanedResponse.range(of: "}", options: .backwards) {
            // Extract raw JSON
            jsonString = String(cleanedResponse[jsonStart.lowerBound...jsonEnd.lowerBound])
        }
        
        // Clean up the JSON string
        jsonString = jsonString.trimmingCharacters(in: .whitespacesAndNewlines)
        
        #if DEBUG
        print("=== Extracted JSON Start ===")
        print(jsonString.prefix(1500))
        print("=== Extracted JSON End ===")
        #endif
        
        guard let jsonData = jsonString.data(using: .utf8) else {
            throw ResearchError.parseError("Invalid JSON string - could not convert to data")
        }
        
        do {
            let decoder = JSONDecoder()
            let parsed = try decoder.decode(ParsedResearchResponse.self, from: jsonData)
            
            // Map insights using flexible accessors
            let insights = parsed.holdingInsights.map { insight in
                HoldingInsight(
                    id: UUID().uuidString,
                    tradingSymbol: insight.symbolValue,
                    holdingName: insight.nameValue,
                    holdingValue: insight.valueAmount,
                    impact: HoldingInsight.ImpactType(rawValue: insight.impactType) ?? .neutral,
                    impactScore: insight.scoreValue,
                    summary: insight.summaryText,
                    newsHighlights: insight.newsItems.map { news in
                        NewsHighlight(
                            headline: news.headlineText,
                            source: news.source,
                            url: news.urlText,
                            sentiment: news.sentimentText
                        )
                    },
                    recommendation: insight.recommendation
                )
            }
            
            // Map suggestions using flexible accessors
            let suggestions = (parsed.suggestions ?? []).map { suggestion in
                Suggestion(
                    title: suggestion.titleText,
                    shortDescription: suggestion.shortDesc,
                    detailedAnalysis: suggestion.detailedText,
                    actionType: Suggestion.ActionType(rawValue: suggestion.actionValue) ?? .hold,
                    relatedHoldings: suggestion.holdingsArray,
                    sources: (suggestion.sources ?? []).map { source in
                        NewsHighlight(
                            headline: source.headlineText,
                            source: source.source,
                            url: source.urlText,
                            sentiment: source.sentimentText
                        )
                    },
                    priority: suggestion.priorityValue
                )
            }
            
            return PortfolioResearch(
                status: .completed,
                insights: insights,
                suggestions: suggestions,
                overallSummary: parsed.summary,
                marketSentiment: parsed.sentiment,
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
    let overallSummary: String?
    let overall_summary: String?
    let marketSentiment: String?
    let market_sentiment: String?
    let insights: [ParsedInsight]?
    let suggestions: [ParsedSuggestion]?
    
    var summary: String {
        overallSummary ?? overall_summary ?? "Market analysis completed"
    }
    
    var sentiment: String {
        marketSentiment ?? market_sentiment ?? "neutral"
    }
    
    var holdingInsights: [ParsedInsight] {
        insights ?? []
    }
}

private struct ParsedInsight: Codable {
    let tradingSymbol: String?
    let trading_symbol: String?
    let symbol: String?
    let holdingName: String?
    let holding_name: String?
    let name: String?
    let holdingValue: Double?
    let holding_value: Double?
    let value: Double?
    let impact: String?
    let impactScore: Int?
    let impact_score: Int?
    let score: Int?
    let summary: String?
    let analysis: String?
    let newsHighlights: [ParsedNewsHighlight]?
    let news_highlights: [ParsedNewsHighlight]?
    let news: [ParsedNewsHighlight]?
    let recommendation: String?
    
    var symbolValue: String {
        tradingSymbol ?? trading_symbol ?? symbol ?? "UNKNOWN"
    }
    
    var nameValue: String {
        holdingName ?? holding_name ?? name ?? symbolValue
    }
    
    var valueAmount: Double {
        holdingValue ?? holding_value ?? value ?? 0
    }
    
    var impactType: String {
        impact ?? "neutral"
    }
    
    var scoreValue: Int {
        impactScore ?? impact_score ?? score ?? 0
    }
    
    var summaryText: String {
        summary ?? analysis ?? ""
    }
    
    var newsItems: [ParsedNewsHighlight] {
        newsHighlights ?? news_highlights ?? news ?? []
    }
}

private struct ParsedNewsHighlight: Codable {
    let headline: String?
    let title: String?
    let source: String?
    let url: String?
    let link: String?
    let sentiment: String?
    
    var headlineText: String {
        headline ?? title ?? "News article"
    }
    
    var urlText: String? {
        url ?? link
    }
    
    var sentimentText: String {
        sentiment ?? "neutral"
    }
}

private struct ParsedSuggestion: Codable {
    let title: String?
    let shortDescription: String?
    let short_description: String?
    let description: String?
    let detailedAnalysis: String?
    let detailed_analysis: String?
    let analysis: String?
    let actionType: String?
    let action_type: String?
    let action: String?
    let relatedHoldings: [String]?
    let related_holdings: [String]?
    let holdings: [String]?
    let sources: [ParsedNewsHighlight]?
    let priority: Int?
    
    var titleText: String {
        title ?? "Suggestion"
    }
    
    var shortDesc: String {
        shortDescription ?? short_description ?? description ?? ""
    }
    
    var detailedText: String {
        detailedAnalysis ?? detailed_analysis ?? analysis ?? shortDesc
    }
    
    var actionValue: String {
        actionType ?? action_type ?? action ?? "hold"
    }
    
    var holdingsArray: [String] {
        relatedHoldings ?? related_holdings ?? holdings ?? []
    }
    
    var priorityValue: Int {
        priority ?? 5
    }
}

// MARK: - Exa Research Status

private struct ExaResearchStatus {
    let status: String
    let output: [String: Any]?
    let error: String?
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

