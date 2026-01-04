import Foundation

// MARK: - Research Status

enum ResearchStatus: String, Codable {
    case idle
    case researching
    case completed
    case failed
}

// MARK: - Holding Insight

struct HoldingInsight: Codable, Identifiable {
    let id: String
    let tradingSymbol: String
    let holdingName: String
    let holdingValue: Double // For sorting by amount
    let impact: ImpactType
    let impactScore: Int // -100 to +100
    let summary: String
    let newsHighlights: [NewsHighlight]
    let recommendation: String?
    
    enum ImpactType: String, Codable {
        case positive
        case negative
        case neutral
    }
}

// MARK: - Suggestion

struct Suggestion: Codable, Identifiable {
    let id: String
    let title: String
    let shortDescription: String
    let detailedAnalysis: String
    let actionType: ActionType
    let relatedHoldings: [String] // Holding names
    let sources: [NewsHighlight]
    let priority: Int // 1-4, lower is higher priority
    
    enum ActionType: String, Codable {
        case buy
        case sell
        case hold
        case rebalance
        case watchlist
    }
    
    init(
        id: String = UUID().uuidString,
        title: String,
        shortDescription: String,
        detailedAnalysis: String,
        actionType: ActionType,
        relatedHoldings: [String] = [],
        sources: [NewsHighlight] = [],
        priority: Int = 1
    ) {
        self.id = id
        self.title = title
        self.shortDescription = shortDescription
        self.detailedAnalysis = detailedAnalysis
        self.actionType = actionType
        self.relatedHoldings = relatedHoldings
        self.sources = sources
        self.priority = priority
    }
}

// MARK: - News Highlight

struct NewsHighlight: Codable, Identifiable {
    let id: String
    let headline: String
    let source: String?
    let url: String?
    let sentiment: String // positive, negative, neutral
    
    init(id: String = UUID().uuidString, headline: String, source: String?, url: String? = nil, sentiment: String) {
        self.id = id
        self.headline = headline
        self.source = source
        self.url = url
        self.sentiment = sentiment
    }
    
    var newsURL: URL? {
        guard let urlString = url else { return nil }
        return URL(string: urlString)
    }
}

// MARK: - Portfolio Research

struct PortfolioResearch: Codable {
    let id: String
    let createdAt: Date
    let expiresAt: Date
    let status: ResearchStatus
    let insights: [HoldingInsight]
    let suggestions: [Suggestion]
    let overallSummary: String?
    let marketSentiment: String? // bullish, bearish, neutral
    let aiProvider: String
    let aiModel: String
    
    init(
        id: String = UUID().uuidString,
        createdAt: Date = Date(),
        expiresAt: Date = Calendar.current.date(byAdding: .hour, value: 24, to: Date()) ?? Date(),
        status: ResearchStatus = .researching,
        insights: [HoldingInsight] = [],
        suggestions: [Suggestion] = [],
        overallSummary: String? = nil,
        marketSentiment: String? = nil,
        aiProvider: String = "perplexity",
        aiModel: String = "sonar-pro"
    ) {
        self.id = id
        self.createdAt = createdAt
        self.expiresAt = expiresAt
        self.status = status
        self.insights = insights
        self.suggestions = suggestions
        self.overallSummary = overallSummary
        self.marketSentiment = marketSentiment
        self.aiProvider = aiProvider
        self.aiModel = aiModel
    }
    
    var isExpired: Bool {
        Date() >= expiresAt
    }
    
    /// Positive insights sorted by holding value (highest first)
    var positiveInsights: [HoldingInsight] {
        insights.filter { $0.impact == .positive }.sorted { $0.holdingValue > $1.holdingValue }
    }
    
    /// Negative insights sorted by holding value (highest first)
    var negativeInsights: [HoldingInsight] {
        insights.filter { $0.impact == .negative }.sorted { $0.holdingValue > $1.holdingValue }
    }
    
    var neutralInsights: [HoldingInsight] {
        insights.filter { $0.impact == .neutral }.sorted { $0.holdingValue > $1.holdingValue }
    }
    
    /// Top 4 suggestions sorted by priority
    var topSuggestions: [Suggestion] {
        Array(suggestions.sorted { $0.priority < $1.priority }.prefix(4))
    }
}

// MARK: - AI Research Request

struct AIResearchRequest: Codable {
    let holdings: [HoldingForResearch]
    let marketContext: String?
}

struct HoldingForResearch: Codable {
    let symbol: String
    let name: String
    let exchange: String
    let quantity: String
    let currentValue: Double
    let pnlPercent: Double
}

