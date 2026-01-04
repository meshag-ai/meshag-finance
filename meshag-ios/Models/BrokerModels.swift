import Foundation

// MARK: - Session Model

/// Represents an authenticated broker session with actual broker tokens
struct BrokerSession: Codable, Sendable {
    let broker: Broker
    let userId: String
    let userName: String
    let email: String?
    
    // Actual broker tokens for direct API calls
    let accessToken: String
    let publicToken: String?
    let enctoken: String?  // Zerodha specific
    let refreshToken: String?
    
    let expiresAt: Date?
    let createdAt: Date
    
    // Broker-specific API key (needed for auth header)
    let apiKey: String?
    
    /// Checks if the session has expired
    var isExpired: Bool {
        guard let expiresAt = expiresAt else {
            // If no expiry, assume valid for the current day (broker tokens usually expire daily)
            return !Calendar.current.isDateInToday(createdAt)
        }
        return Date() >= expiresAt
    }
    
    /// Authorization header for Zerodha API
    /// Format: "token api_key:access_token"
    var zerodhaAuthHeader: String? {
        guard broker == .zerodha, let apiKey = apiKey else { return nil }
        return "token \(apiKey):\(accessToken)"
    }
}

// MARK: - Portfolio Models

struct Portfolio: Codable, Sendable {
    let holdings: [Holding]
    let totalInvestment: Double
    let currentValue: Double
    let totalPnL: Double
    let totalPnLPercent: Double
    
    /// Stock holdings only
    var stockHoldings: [Holding] {
        holdings.filter { $0.holdingType == .stock }
    }
    
    /// Mutual fund holdings only
    var mfHoldings: [Holding] {
        holdings.filter { $0.holdingType == .mutualFund }
    }
}

// MARK: - Holding Type

enum HoldingType: String, Codable, Sendable {
    case stock
    case mutualFund
}

// MARK: - Holding

struct Holding: Codable, Sendable, Identifiable {
    let tradingSymbol: String
    let name: String           // Full name of stock/fund
    let exchange: String
    let isin: String?
    let quantity: Int          // For stocks (integer shares)
    let units: Double          // For MFs (can be fractional)
    let averagePrice: Double
    let lastPrice: Double
    let pnl: Double
    let pnlPercent: Double
    let instrumentToken: Int?
    let holdingType: HoldingType
    let folioNumber: String?   // For MFs
    
    var id: String {
        if let folio = folioNumber {
            return "\(tradingSymbol)-\(folio)"
        }
        return "\(tradingSymbol)-\(exchange)"
    }
    
    /// Display name - use full name if available, otherwise trading symbol
    var displayName: String {
        name.isEmpty ? tradingSymbol : name
    }
    
    /// Current value of the holding
    var currentValue: Double {
        if holdingType == .mutualFund {
            return lastPrice * units
        }
        return lastPrice * Double(quantity)
    }
    
    /// Investment value of the holding
    var investedValue: Double {
        if holdingType == .mutualFund {
            return averagePrice * units
        }
        return averagePrice * Double(quantity)
    }
    
    /// Display name for quantity/units
    var quantityDisplay: String {
        if holdingType == .mutualFund {
            return String(format: "%.3f units", units)
        }
        return "\(quantity) shares"
    }
}

// MARK: - User Profile

struct BrokerUserProfile: Codable, Sendable {
    let userId: String
    let userName: String
    let email: String?
    let broker: Broker
}
