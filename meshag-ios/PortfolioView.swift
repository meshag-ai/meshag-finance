import SwiftUI

struct PortfolioView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var researchManager = ResearchManager.shared
    @StateObject private var aiConfigManager = AIConfigurationManager.shared
    
    @State private var portfolio: Portfolio?
    @State private var isLoadingHoldings = true
    @State private var holdingsError: String?
    @State private var showSettings = false
    
    private let apiService = BrokerAPIService()
    
    private let backgroundColor = Color(red: 0.06, green: 0.10, blue: 0.17)
    private let cardColor = Color(red: 0.09, green: 0.13, blue: 0.20)

    var body: some View {
        NavigationStack {
            Group {
                if isLoadingHoldings {
                    loadingView(message: "Loading portfolio...")
                } else if let error = holdingsError {
                    errorView(message: error)
                } else if let portfolio = portfolio {
                    // Show portfolio content with inline research state
                    portfolioContent(portfolio: portfolio)
                } else {
                    loadingView(message: "Loading...")
                }
            }
            .background(backgroundColor.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showSettings) {
                SettingsView()
                    .environmentObject(appState)
            }
        }
        .task {
            await loadHoldingsAndResearch()
        }
    }
    
    // MARK: - Data Loading
    
    private func loadHoldingsAndResearch() async {
        guard let session = appState.currentSession else {
            holdingsError = "No active session"
            isLoadingHoldings = false
            return
        }
        
        isLoadingHoldings = true
        holdingsError = nil
        
        do {
            // Fetch holdings from broker
            portfolio = try await apiService.fetchPortfolio(session: session)
            isLoadingHoldings = false
            
            // Check if we need new research
            if researchManager.needsResearch {
                await startResearch()
            }
        } catch let error as BrokerAPIError {
            if case .tokenExpired = error {
                appState.signOut()
            }
            holdingsError = error.localizedDescription
            isLoadingHoldings = false
        } catch {
            holdingsError = error.localizedDescription
            isLoadingHoldings = false
        }
    }
    
    private func startResearch() async {
        guard let holdings = portfolio?.holdings, !holdings.isEmpty else {
            return
        }
        
        // Get AI config
        guard let aiConfig = aiConfigManager.selectedConfiguration,
              let apiKey = aiConfigManager.getAPIKey(for: aiConfig.id) else {
            // Use default Gemini if no config - but won't work without API key
            // Show error or prompt to configure AI
            return
        }
        
        await researchManager.startResearch(
            holdings: holdings,
            aiConfig: aiConfig,
            apiKey: apiKey
        )
    }
    
    // MARK: - Views
    
    private func loadingView(message: String) -> some View {
        VStack(spacing: 16) {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                .scaleEffect(1.2)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.7))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private func errorView(message: String) -> some View {
        VStack(spacing: 20) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 48))
                .foregroundStyle(.orange)
            
            Text("Something went wrong")
                .font(.headline)
                .foregroundStyle(.white)
            
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.7))
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            Button {
                Task { await loadHoldingsAndResearch() }
            } label: {
                Text("Try Again")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(Color.blue)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private func portfolioContent(portfolio: Portfolio) -> some View {
        ScrollView(.vertical, showsIndicators: true) {
            VStack(spacing: 20) {
                header
                
                // Portfolio value card (always visible)
                portfolioValueCard(portfolio: portfolio)
                
                // Research section - inline states
                researchSection
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 32)
        }
        .scrollBounceBehavior(.basedOnSize)
        .refreshable {
            researchManager.clearCache()
            await loadHoldingsAndResearch()
        }
        .onAppear {
            // Trigger research if needed
            if researchManager.needsResearch && researchManager.status != .researching {
                Task { await startResearch() }
            }
        }
    }
    
    // MARK: - Research Section (inline)
    
    @ViewBuilder
    private var researchSection: some View {
        if researchManager.status == .researching {
            // Inline researching card
            researchingCard
        } else if let research = researchManager.currentResearch, research.status == .completed {
            // Show insights
            researchInsights(research: research)
        } else if researchManager.status == .failed {
            // Error card
            researchErrorCard
        } else {
            // Waiting to start research
            researchingCard
        }
    }
    
    private var researchingCard: some View {
        VStack(spacing: 16) {
            HStack(spacing: 12) {
                // Animated indicator
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .blue))
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Researching Your Holdings")
                        .font(.headline)
                        .foregroundStyle(.white)
                    
                    Text("Analyzing news & market events...")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                }
                
                Spacer()
            }
            
            // Progress hint
            if let holdings = portfolio?.holdings {
                Text("Analyzing \(holdings.count) holdings with AI")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.5))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [Color.blue.opacity(0.15), cardColor],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    
    private var researchErrorCard: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.title2)
                    .foregroundStyle(.orange)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Research Failed")
                        .font(.headline)
                        .foregroundStyle(.white)
                    
                    Text(researchManager.errorMessage ?? "Unable to analyze holdings")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                }
                
                Spacer()
            }
            
            Button {
                Task { await startResearch() }
            } label: {
                Text("Retry")
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Color.blue)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(16)
        .background(cardColor)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    
    private func researchInsights(research: PortfolioResearch) -> some View {
        VStack(spacing: 20) {
            // Suggestions card (top priority)
            if !research.topSuggestions.isEmpty {
                suggestionsCard(suggestions: research.topSuggestions)
            }
            
            // Negative impacts (show first - important)
            if !research.negativeInsights.isEmpty {
                insightsSection(
                    title: "Negative Impact",
                    icon: "arrow.down.circle.fill",
                    color: .red,
                    insights: research.negativeInsights
                )
            }
            
            // Positive impacts
            if !research.positiveInsights.isEmpty {
                insightsSection(
                    title: "Positive Impact",
                    icon: "arrow.up.circle.fill",
                    color: .green,
                    insights: research.positiveInsights
                )
            }
            
            // Neutral
            if !research.neutralInsights.isEmpty {
                insightsSection(
                    title: "No Significant Impact",
                    icon: "minus.circle.fill",
                    color: .gray,
                    insights: research.neutralInsights
                )
            }
            
            // Last updated footer
            lastUpdatedFooter(research: research)
        }
    }
    
    // MARK: - Suggestions Card
    
    private func suggestionsCard(suggestions: [Suggestion]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "lightbulb.fill")
                    .foregroundStyle(.yellow)
                Text("Suggestions")
                    .font(.headline)
                    .foregroundStyle(.white)
            }
            
            VStack(spacing: 8) {
                ForEach(suggestions) { suggestion in
                    SuggestionRow(suggestion: suggestion)
                }
            }
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [Color.yellow.opacity(0.1), cardColor],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    
    // MARK: - Portfolio Value Card (always visible)
    
    private func portfolioValueCard(portfolio: Portfolio) -> some View {
        VStack(spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Portfolio Value")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                    Text(formatCurrency(portfolio.currentValue))
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    HStack(spacing: 8) {
                        Label(formatCurrency(portfolio.totalPnL, showSign: true), 
                              systemImage: portfolio.totalPnL >= 0 ? "arrow.up.right" : "arrow.down.right")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(portfolio.totalPnL >= 0 ? .green : .red)
                            .labelStyle(.titleAndIcon)
                        Text("Total P&L")
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.6))
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: portfolio.totalPnLPercent >= 0 ? "chart.line.uptrend.xyaxis" : "chart.line.downtrend.xyaxis")
                            .font(.caption.bold())
                        Text(String(format: "%+.2f%%", portfolio.totalPnLPercent))
                            .font(.caption.bold())
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background((portfolio.totalPnLPercent >= 0 ? Color.green : Color.red).opacity(0.15))
                    .foregroundStyle(portfolio.totalPnLPercent >= 0 ? .green : .red)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }
            
            Divider()
                .background(Color.white.opacity(0.1))
            
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Invested")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                    Text(formatCurrency(portfolio.totalInvestment))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Holdings")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                    Text("\(portfolio.holdings.count)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                }
            }
        }
        .padding(16)
        .background(cardColor)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: .black.opacity(0.25), radius: 12, x: 0, y: 8)
    }

    // MARK: - Components

    private var header: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(cardColor)
                Image(systemName: "person.fill")
                    .foregroundStyle(.white.opacity(0.9))
            }
            .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 2) {
                Text("Welcome back")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
                Text(appState.currentSession?.userName ?? "User")
                    .font(.headline)
                    .foregroundStyle(.white)
            }
            
            Spacer()
            
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(.white.opacity(0.9))
            }
            .frame(width: 40, height: 40)
        }
    }
    
    
    private func insightsSection(title: String, icon: String, color: Color, insights: [HoldingInsight]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text("(\(insights.count))")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.6))
            }
            .padding(.horizontal, 4)
            
            VStack(spacing: 10) {
                ForEach(insights) { insight in
                    InsightRow(insight: insight, accentColor: color)
                }
            }
        }
    }
    
    private func lastUpdatedFooter(research: PortfolioResearch) -> some View {
        VStack(spacing: 8) {
            Divider()
                .background(Color.white.opacity(0.1))
            
            HStack {
                Image(systemName: "clock")
                    .font(.caption)
                Text("Last researched: \(research.createdAt, style: .relative) ago")
                    .font(.caption)
                
                Spacer()
                
                // AI model used
                Text("\(research.aiModel)")
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.blue.opacity(0.2))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            }
            .foregroundStyle(.white.opacity(0.5))
        }
        .padding(.top, 8)
    }
    
    // MARK: - Helpers
    
    private func sentimentIcon(_ sentiment: String) -> String {
        switch sentiment.lowercased() {
        case "bullish": return "chart.line.uptrend.xyaxis"
        case "bearish": return "chart.line.downtrend.xyaxis"
        default: return "minus"
        }
    }
    
    private func sentimentColor(_ sentiment: String) -> Color {
        switch sentiment.lowercased() {
        case "bullish": return .green
        case "bearish": return .red
        default: return .gray
        }
    }
    
    private func formatCurrency(_ value: Double, showSign: Bool = false) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencySymbol = "₹"
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        
        if showSign && value > 0 {
            return "+" + (formatter.string(from: NSNumber(value: value)) ?? "₹0.00")
        }
        return formatter.string(from: NSNumber(value: value)) ?? "₹0.00"
    }
}

// MARK: - Insight Row

private struct InsightRow: View {
    let insight: HoldingInsight
    let accentColor: Color
    
    @State private var isExpanded = false
    
    private let cardColor = Color(red: 0.09, green: 0.13, blue: 0.20)
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Main row (always visible)
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 12) {
                    // Impact score badge
                    ZStack {
                        Circle()
                            .fill(accentColor.opacity(0.2))
                        Text("\(insight.impactScore > 0 ? "+" : "")\(insight.impactScore)")
                            .font(.caption.bold())
                            .foregroundStyle(accentColor)
                    }
                    .frame(width: 44, height: 44)
                    
                    // Holding info
                    VStack(alignment: .leading, spacing: 4) {
                        Text(insight.holdingName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                        
                        // Show holding value
                        if insight.holdingValue > 0 {
                            Text("₹\(formatValue(insight.holdingValue))")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.5))
                        }
                    }
                    
                    Spacer()
                    
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.5))
                }
                .padding(12)
            }
            .buttonStyle(.plain)
            
            // Expanded content
            if isExpanded {
                VStack(alignment: .leading, spacing: 12) {
                    // Summary
                    Text(insight.summary)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.8))
                    
                    // News highlights
                    if !insight.newsHighlights.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Recent News")
                                .font(.caption.bold())
                                .foregroundStyle(.white.opacity(0.6))
                            
                            ForEach(insight.newsHighlights) { news in
                                NewsLinkRow(news: news, sentimentColor: newsColor(news.sentiment))
                            }
                        }
                    }
                    
                    // Recommendation
                    if let recommendation = insight.recommendation {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "lightbulb.fill")
                                .font(.caption)
                                .foregroundStyle(.yellow)
                            
                            Text(recommendation)
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.7))
                        }
                        .padding(10)
                        .background(Color.yellow.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 12)
            }
        }
        .background(cardColor)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 6)
    }
    
    private func newsColor(_ sentiment: String) -> Color {
        switch sentiment.lowercased() {
        case "positive": return .green
        case "negative": return .red
        default: return .gray
        }
    }
    
    private func formatValue(_ value: Double) -> String {
        if value >= 100000 {
            return String(format: "%.2fL", value / 100000)
        } else if value >= 1000 {
            return String(format: "%.2fK", value / 1000)
        }
        return String(format: "%.2f", value)
    }
}

// MARK: - Suggestion Row

private struct SuggestionRow: View {
    let suggestion: Suggestion
    @State private var showDetail = false
    
    private let cardColor = Color(red: 0.09, green: 0.13, blue: 0.20)
    
    private var actionColor: Color {
        switch suggestion.actionType {
        case .buy: return .green
        case .sell: return .red
        case .hold: return .blue
        case .rebalance: return .orange
        case .watchlist: return .purple
        }
    }
    
    private var actionIcon: String {
        switch suggestion.actionType {
        case .buy: return "arrow.up.circle.fill"
        case .sell: return "arrow.down.circle.fill"
        case .hold: return "pause.circle.fill"
        case .rebalance: return "arrow.triangle.2.circlepath"
        case .watchlist: return "eye.fill"
        }
    }
    
    var body: some View {
        Button {
            showDetail = true
        } label: {
            HStack(spacing: 12) {
                // Action icon
                Image(systemName: actionIcon)
                    .font(.title3)
                    .foregroundStyle(actionColor)
                    .frame(width: 32)
                
                // Content
                VStack(alignment: .leading, spacing: 4) {
                    Text(suggestion.title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    
                    Text(suggestion.shortDescription)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.4))
            }
            .padding(12)
            .background(cardColor)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showDetail) {
            SuggestionDetailView(suggestion: suggestion)
        }
    }
}

// MARK: - News Link Row

private struct NewsLinkRow: View {
    let news: NewsHighlight
    let sentimentColor: Color
    
    var body: some View {
        Group {
            if let url = news.newsURL {
                // Clickable news link
                Link(destination: url) {
                    newsContent
                }
            } else {
                // Non-clickable fallback
                newsContent
            }
        }
    }
    
    private var newsContent: some View {
        HStack(alignment: .top, spacing: 8) {
            Circle()
                .fill(sentimentColor)
                .frame(width: 6, height: 6)
                .padding(.top, 6)
            
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(news.headline)
                        .font(.caption)
                        .foregroundStyle(news.newsURL != nil ? .blue : .white.opacity(0.8))
                        .underline(news.newsURL != nil)
                        .multilineTextAlignment(.leading)
                    
                    if news.newsURL != nil {
                        Image(systemName: "arrow.up.right.square")
                            .font(.caption2)
                            .foregroundStyle(.blue.opacity(0.7))
                    }
                }
                
                if let source = news.source {
                    Text(source)
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.4))
                }
            }
            
            Spacer(minLength: 0)
        }
    }
}

#Preview {
    PortfolioView()
        .environmentObject(AppState(isAuthenticated: true, isSplashFinished: true))
}
