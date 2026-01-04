import Foundation

/// Service for making direct API calls to brokers
@MainActor
final class BrokerAPIService {
    
    // MARK: - Zerodha API Endpoints
    private enum ZerodhaAPI {
        static let baseURL = "https://api.kite.trade"
        static let holdings = "/portfolio/holdings"
        static let mfHoldings = "/mf/holdings"
        static let positions = "/portfolio/positions"
        static let profile = "/user/profile"
        static let margins = "/user/margins"
        static let orders = "/orders"
        static let quote = "/quote"
    }
    
    // MARK: - Public Methods
    
    /// Fetches all holdings (stocks + mutual funds) from broker
    func fetchAllHoldings(session: BrokerSession) async throws -> [Holding] {
        switch session.broker {
        case .zerodha:
            // Fetch both stocks and MFs in parallel
            async let stockHoldings = fetchZerodhaStockHoldings(session: session)
            async let mfHoldings = fetchZerodhaMFHoldings(session: session)
            
            let stocks = (try? await stockHoldings) ?? []
            let mfs = (try? await mfHoldings) ?? []
            
            return stocks + mfs
        }
    }
    
    /// Fetches only stock holdings from broker
    func fetchStockHoldings(session: BrokerSession) async throws -> [Holding] {
        switch session.broker {
        case .zerodha:
            return try await fetchZerodhaStockHoldings(session: session)
        }
    }
    
    /// Fetches only mutual fund holdings from broker
    func fetchMFHoldings(session: BrokerSession) async throws -> [Holding] {
        switch session.broker {
        case .zerodha:
            return try await fetchZerodhaMFHoldings(session: session)
        }
    }
    
    /// Fetches user profile from broker
    func fetchProfile(session: BrokerSession) async throws -> BrokerUserProfile {
        switch session.broker {
        case .zerodha:
            return try await fetchZerodhaProfile(session: session)
        }
    }
    
    /// Fetches complete portfolio with calculated values
    func fetchPortfolio(session: BrokerSession) async throws -> Portfolio {
        let holdings = try await fetchAllHoldings(session: session)
        
        var totalInvestment: Double = 0
        var currentValue: Double = 0
        
        for holding in holdings {
            if holding.holdingType == .mutualFund {
                // For MFs, use units instead of quantity
                totalInvestment += holding.averagePrice * holding.units
                currentValue += holding.lastPrice * holding.units
            } else {
                totalInvestment += holding.averagePrice * Double(holding.quantity)
                currentValue += holding.lastPrice * Double(holding.quantity)
            }
        }
        
        let totalPnL = currentValue - totalInvestment
        let totalPnLPercent = totalInvestment > 0 ? (totalPnL / totalInvestment) * 100 : 0
        
        return Portfolio(
            holdings: holdings,
            totalInvestment: totalInvestment,
            currentValue: currentValue,
            totalPnL: totalPnL,
            totalPnLPercent: totalPnLPercent
        )
    }
    
    // MARK: - Zerodha Stock Holdings
    
    private func fetchZerodhaStockHoldings(session: BrokerSession) async throws -> [Holding] {
        let url = URL(string: ZerodhaAPI.baseURL + ZerodhaAPI.holdings)!
        let data = try await makeZerodhaRequest(url: url, session: session)
        
        let response = try JSONDecoder().decode(ZerodhaHoldingsResponse.self, from: data)
        
        guard response.status == "success" else {
            throw BrokerAPIError.apiError(response.message ?? "Failed to fetch holdings")
        }
        
        return response.data?.map { holding in
            let investment = holding.averagePrice * Double(holding.quantity)
            let currentVal = holding.lastPrice * Double(holding.quantity)
            let pnlPercent = investment > 0 ? ((currentVal - investment) / investment) * 100 : 0
            
            // Format trading symbol as a readable name
            // e.g., "RELIANCE" stays as "RELIANCE", "TATASTEEL-BE" becomes "TATA STEEL"
            let name = formatStockName(holding.tradingsymbol)
            
            return Holding(
                tradingSymbol: holding.tradingsymbol,
                name: name,
                exchange: holding.exchange,
                isin: holding.isin,
                quantity: holding.quantity,
                units: Double(holding.quantity),
                averagePrice: holding.averagePrice,
                lastPrice: holding.lastPrice,
                pnl: holding.pnl,
                pnlPercent: pnlPercent,
                instrumentToken: holding.instrumentToken,
                holdingType: .stock,
                folioNumber: nil
            )
        } ?? []
    }
    
    /// Formats stock trading symbol into a readable name
    private func formatStockName(_ symbol: String) -> String {
        // Remove common suffixes like -BE, -BL, -EQ etc.
        let name = symbol
            .replacingOccurrences(of: "-BE", with: "")
            .replacingOccurrences(of: "-BL", with: "")
            .replacingOccurrences(of: "-EQ", with: "")
            .replacingOccurrences(of: "-N1", with: "")
            .replacingOccurrences(of: "-N2", with: "")
            .replacingOccurrences(of: "-N3", with: "")
        
        return name
    }
    
    // MARK: - Zerodha Mutual Fund Holdings
    
    private func fetchZerodhaMFHoldings(session: BrokerSession) async throws -> [Holding] {
        let url = URL(string: ZerodhaAPI.baseURL + ZerodhaAPI.mfHoldings)!
        let data = try await makeZerodhaRequest(url: url, session: session)
        
        let response = try JSONDecoder().decode(ZerodhaMFHoldingsResponse.self, from: data)
        
        guard response.status == "success" else {
            throw BrokerAPIError.apiError(response.message ?? "Failed to fetch MF holdings")
        }
        
        return response.data?.map { mf in
            let investment = mf.averagePrice * mf.quantity
            let pnlPercent = investment > 0 ? (mf.pnl / investment) * 100 : 0
            
            return Holding(
                tradingSymbol: mf.tradingsymbol,
                name: mf.fund,  // Use the full fund name
                exchange: "MF",
                isin: mf.isin,
                quantity: Int(mf.quantity),
                units: mf.quantity,
                averagePrice: mf.averagePrice,
                lastPrice: mf.lastPrice,
                pnl: mf.pnl,
                pnlPercent: pnlPercent,
                instrumentToken: nil,
                holdingType: .mutualFund,
                folioNumber: mf.folio
            )
        } ?? []
    }
    
    // MARK: - Zerodha Profile
    
    private func fetchZerodhaProfile(session: BrokerSession) async throws -> BrokerUserProfile {
        let url = URL(string: ZerodhaAPI.baseURL + ZerodhaAPI.profile)!
        let data = try await makeZerodhaRequest(url: url, session: session)
        
        let response = try JSONDecoder().decode(ZerodhaProfileResponse.self, from: data)
        
        guard response.status == "success", let profile = response.data else {
            throw BrokerAPIError.apiError(response.message ?? "Failed to fetch profile")
        }
        
        return BrokerUserProfile(
            userId: profile.userId,
            userName: profile.userName,
            email: profile.email,
            broker: .zerodha
        )
    }
    
    // MARK: - Network Request
    
    private func makeZerodhaRequest(url: URL, session: BrokerSession) async throws -> Data {
        guard let authHeader = session.zerodhaAuthHeader else {
            throw BrokerAPIError.invalidSession
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(authHeader, forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("kiteconnect-ios", forHTTPHeaderField: "X-Kite-Version")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw BrokerAPIError.invalidResponse
        }
        
        switch httpResponse.statusCode {
        case 200:
            return data
        case 401, 403:
            throw BrokerAPIError.tokenExpired
        case 429:
            throw BrokerAPIError.rateLimited
        default:
            throw BrokerAPIError.httpError(httpResponse.statusCode)
        }
    }
}

// MARK: - Zerodha Stock Holdings Response

private struct ZerodhaHoldingsResponse: Codable {
    let status: String
    let message: String?
    let data: [ZerodhaHolding]?
}

private struct ZerodhaHolding: Codable {
    let tradingsymbol: String
    let exchange: String
    let isin: String?
    let quantity: Int
    let averagePrice: Double
    let lastPrice: Double
    let pnl: Double
    let instrumentToken: Int?
    
    enum CodingKeys: String, CodingKey {
        case tradingsymbol
        case exchange
        case isin
        case quantity
        case averagePrice = "average_price"
        case lastPrice = "last_price"
        case pnl
        case instrumentToken = "instrument_token"
    }
}

// MARK: - Zerodha MF Holdings Response

private struct ZerodhaMFHoldingsResponse: Codable {
    let status: String
    let message: String?
    let data: [ZerodhaMFHolding]?
}

private struct ZerodhaMFHolding: Codable {
    let folio: String
    let fund: String
    let tradingsymbol: String
    let isin: String?
    let quantity: Double  // Units (can be fractional)
    let averagePrice: Double
    let lastPrice: Double
    let pnl: Double
    
    enum CodingKeys: String, CodingKey {
        case folio
        case fund
        case tradingsymbol
        case isin
        case quantity
        case averagePrice = "average_price"
        case lastPrice = "last_price"
        case pnl
    }
}

// MARK: - Zerodha Profile Response

private struct ZerodhaProfileResponse: Codable {
    let status: String
    let message: String?
    let data: ZerodhaProfile?
}

private struct ZerodhaProfile: Codable {
    let userId: String
    let userName: String
    let email: String?
    
    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case userName = "user_name"
        case email
    }
}

// MARK: - Errors

enum BrokerAPIError: LocalizedError {
    case invalidSession
    case invalidResponse
    case tokenExpired
    case rateLimited
    case httpError(Int)
    case apiError(String)
    
    var errorDescription: String? {
        switch self {
        case .invalidSession:
            return "Invalid session. Please login again."
        case .invalidResponse:
            return "Invalid response from broker"
        case .tokenExpired:
            return "Session expired. Please login again."
        case .rateLimited:
            return "Too many requests. Please try again later."
        case .httpError(let code):
            return "Server error (HTTP \(code))"
        case .apiError(let message):
            return message
        }
    }
}
