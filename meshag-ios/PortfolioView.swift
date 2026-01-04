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
    
    // Editorial minimalism palette
    private let backgroundColor = Color(red: 0.067, green: 0.067, blue: 0.067)
    private let textPrimary = Color(red: 0.96, green: 0.96, blue: 0.95)
    private let textSecondary = Color(red: 0.96, green: 0.96, blue: 0.95).opacity(0.5)
    private let cardColor = Color(red: 0.10, green: 0.10, blue: 0.10)
    private let dividerColor = Color(red: 0.96, green: 0.96, blue: 0.95).opacity(0.08)

    var body: some View {
        NavigationStack {
            ZStack {
                backgroundColor.ignoresSafeArea()
                
                // Subtle noise texture
                NoiseTexture()
                    .opacity(0.03)
                    .ignoresSafeArea()
                
                Group {
                    if isLoadingHoldings {
                        loadingView(message: "Loading portfolio...")
                    } else if let error = holdingsError {
                        errorView(message: error)
                    } else if let portfolio = portfolio {
                        portfolioContent(portfolio: portfolio)
                    } else {
                        loadingView(message: "Loading...")
                    }
                }
            }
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
            portfolio = try await apiService.fetchPortfolio(session: session)
            isLoadingHoldings = false
            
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
        
        guard let aiConfig = aiConfigManager.selectedConfiguration,
              let apiKey = aiConfigManager.getAPIKey(for: aiConfig.id) else {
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
                .progressViewStyle(CircularProgressViewStyle(tint: textPrimary))
                .scaleEffect(1.0)
            Text(message)
                .font(.system(size: 13, weight: .regular))
                .tracking(0.3)
                .foregroundStyle(textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private func errorView(message: String) -> some View {
        VStack(spacing: 24) {
            VStack(spacing: 12) {
                Text("Something went wrong")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(textPrimary)
                
                Text(message)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(textSecondary)
                    .multilineTextAlignment(.center)
            }
            
            Button {
                Task { await loadHoldingsAndResearch() }
            } label: {
                Text("Try Again")
                    .font(.system(size: 14, weight: .medium))
                    .tracking(0.5)
                    .foregroundStyle(backgroundColor)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(textPrimary)
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private func portfolioContent(portfolio: Portfolio) -> some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 32) {
                header
                
                portfolioValueSection(portfolio: portfolio)
                
                researchSection
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
            .padding(.bottom, 48)
        }
        .scrollBounceBehavior(.basedOnSize)
        .refreshable {
            researchManager.clearCache()
            await loadHoldingsAndResearch()
        }
        .onAppear {
            Task {
                if researchManager.getPendingExaJob() != nil {
                    await researchManager.resumePendingExaJob()
                } else if researchManager.needsResearch && researchManager.status != .researching {
                    await startResearch()
                }
            }
        }
    }
    
    // MARK: - Header
    
    private var header: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text("PORTFOLIO")
                    .font(.system(size: 11, weight: .medium))
                    .tracking(3)
                    .foregroundStyle(textSecondary)
                
                Text(appState.currentSession?.userName ?? "Welcome")
                    .font(.system(size: 20, weight: .light))
                    .tracking(0.5)
                    .foregroundStyle(textPrimary)
            }
            
            Spacer()
            
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 18, weight: .light))
                    .foregroundStyle(textPrimary.opacity(0.6))
                    .frame(width: 44, height: 44)
            }
        }
    }
    
    // MARK: - Portfolio Value Section
    
    private func portfolioValueSection(portfolio: Portfolio) -> some View {
        VStack(spacing: 24) {
            // Main value
            VStack(spacing: 8) {
                Text(formatCurrency(portfolio.currentValue))
                    .font(.system(size: 42, weight: .light))
                    .tracking(1)
                    .foregroundStyle(textPrimary)
                
                HStack(spacing: 12) {
                    // P&L
                    HStack(spacing: 4) {
                        Image(systemName: portfolio.totalPnL >= 0 ? "arrow.up" : "arrow.down")
                            .font(.system(size: 10, weight: .medium))
                        Text(formatCurrency(abs(portfolio.totalPnL)))
                            .font(.system(size: 13, weight: .medium))
                    }
                    .foregroundStyle(portfolio.totalPnL >= 0 ? Color.green.opacity(0.8) : Color.red.opacity(0.8))
                    
                    // Percentage
                    Text(String(format: "%.2f%%", portfolio.totalPnLPercent))
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(textSecondary)
                }
            }
            
            // Divider
            Rectangle()
                .fill(dividerColor)
                .frame(height: 1)
            
            // Stats row
            HStack {
                VStack(spacing: 4) {
                    Text("INVESTED")
                        .font(.system(size: 10, weight: .medium))
                        .tracking(2)
                        .foregroundStyle(textSecondary)
                    Text(formatCurrency(portfolio.totalInvestment))
                        .font(.system(size: 15, weight: .regular))
                        .foregroundStyle(textPrimary)
                }
                
                Spacer()
                
                Rectangle()
                    .fill(dividerColor)
                    .frame(width: 1, height: 32)
                
                Spacer()
                
                VStack(spacing: 4) {
                    Text("HOLDINGS")
                        .font(.system(size: 10, weight: .medium))
                        .tracking(2)
                        .foregroundStyle(textSecondary)
                    Text("\(portfolio.holdings.count)")
                        .font(.system(size: 15, weight: .regular))
                        .foregroundStyle(textPrimary)
                }
            }
            .padding(.horizontal, 16)
        }
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(cardColor)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(dividerColor, lineWidth: 1)
                )
        )
    }
    
    // MARK: - Research Section
    
    @ViewBuilder
    private var researchSection: some View {
        if researchManager.status == .researching {
            researchingCard
        } else if let research = researchManager.currentResearch, research.status == .completed {
            researchInsights(research: research)
        } else if researchManager.status == .failed {
            researchErrorCard
        } else {
            researchingCard
        }
    }
    
    private var researchingCard: some View {
        VStack(spacing: 16) {
            HStack(spacing: 14) {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: textPrimary))
                    .scaleEffect(0.8)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Analyzing your holdings")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(textPrimary)
                    
                    if let holdings = portfolio?.holdings {
                        Text("\(holdings.count) holdings · searching news & events")
                            .font(.system(size: 12, weight: .regular))
                            .foregroundStyle(textSecondary)
                    }
                }
                
                Spacer()
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(cardColor)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(dividerColor, lineWidth: 1)
                )
        )
    }
    
    private var researchErrorCard: some View {
        VStack(spacing: 16) {
            HStack(spacing: 14) {
                Image(systemName: "exclamationmark.circle")
                    .font(.system(size: 18, weight: .light))
                    .foregroundStyle(.orange.opacity(0.8))
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Research failed")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(textPrimary)
                    
                    Text(researchManager.errorMessage ?? "Unable to analyze")
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(textSecondary)
                }
                
                Spacer()
                
                Button {
                    Task { await startResearch() }
                } label: {
                    Text("Retry")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(textPrimary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .stroke(textPrimary.opacity(0.3), lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(cardColor)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(dividerColor, lineWidth: 1)
                )
        )
    }
    
    private func researchInsights(research: PortfolioResearch) -> some View {
        VStack(spacing: 24) {
            // Suggestions
            if !research.topSuggestions.isEmpty {
                suggestionsSection(suggestions: research.topSuggestions)
            }
            
            // Negative
            if !research.negativeInsights.isEmpty {
                insightsSection(
                    title: "NEGATIVE IMPACT",
                    insights: research.negativeInsights,
                    accentColor: .red
                )
            }
            
            // Positive
            if !research.positiveInsights.isEmpty {
                insightsSection(
                    title: "POSITIVE IMPACT",
                    insights: research.positiveInsights,
                    accentColor: .green
                )
            }
            
            // Neutral
            if !research.neutralInsights.isEmpty {
                insightsSection(
                    title: "NO SIGNIFICANT IMPACT",
                    insights: research.neutralInsights,
                    accentColor: .gray
                )
            }
            
            // Footer
            lastUpdatedFooter(research: research)
        }
    }
    
    // MARK: - Suggestions Section
    
    private func suggestionsSection(suggestions: [Suggestion]) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: "lightbulb")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.yellow.opacity(0.8))
                Text("SUGGESTIONS")
                    .font(.system(size: 11, weight: .medium))
                    .tracking(2)
                    .foregroundStyle(textSecondary)
            }
            
            VStack(spacing: 8) {
                ForEach(suggestions) { suggestion in
                    SuggestionRow(
                        suggestion: suggestion,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                        cardColor: cardColor,
                        dividerColor: dividerColor
                    )
                }
            }
        }
    }
    
    // MARK: - Insights Section
    
    private func insightsSection(title: String, insights: [HoldingInsight], accentColor: Color) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Circle()
                    .fill(accentColor.opacity(0.6))
                    .frame(width: 6, height: 6)
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .tracking(2)
                    .foregroundStyle(textSecondary)
                Text("(\(insights.count))")
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(textSecondary.opacity(0.6))
            }
            
            VStack(spacing: 8) {
                ForEach(insights) { insight in
                    InsightRow(
                        insight: insight,
                        accentColor: accentColor,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                        cardColor: cardColor,
                        dividerColor: dividerColor
                    )
                }
            }
        }
    }
    
    private func lastUpdatedFooter(research: PortfolioResearch) -> some View {
        HStack {
            HStack(spacing: 6) {
                Image(systemName: "clock")
                    .font(.system(size: 10))
                Text("Updated \(research.createdAt, style: .relative) ago")
                    .font(.system(size: 11, weight: .regular))
            }
            
            Spacer()
            
            Text(research.aiModel)
                .font(.system(size: 10, weight: .medium))
                .tracking(0.5)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(cardColor)
                )
        }
        .foregroundStyle(textSecondary.opacity(0.6))
        .padding(.top, 8)
    }
    
    // MARK: - Helpers
    
    private func formatCurrency(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencySymbol = "₹"
        formatter.maximumFractionDigits = 0
        formatter.minimumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? "₹0"
    }
}

// MARK: - Insight Row

private struct InsightRow: View {
    let insight: HoldingInsight
    let accentColor: Color
    let textPrimary: Color
    let textSecondary: Color
    let cardColor: Color
    let dividerColor: Color
    
    @State private var isExpanded = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 14) {
                    // Score
                    Text("\(insight.impactScore > 0 ? "+" : "")\(insight.impactScore)")
                        .font(.system(size: 13, weight: .medium, design: .monospaced))
                        .foregroundStyle(accentColor.opacity(0.8))
                        .frame(width: 40, alignment: .leading)
                    
                    // Name
                    VStack(alignment: .leading, spacing: 2) {
                        Text(insight.holdingName)
                            .font(.system(size: 14, weight: .regular))
                            .foregroundStyle(textPrimary)
                            .lineLimit(1)
                        
                        if insight.holdingValue > 0 {
                            Text("₹\(formatValue(insight.holdingValue))")
                                .font(.system(size: 11, weight: .regular))
                                .foregroundStyle(textSecondary.opacity(0.6))
                        }
                    }
                    
                    Spacer()
                    
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(textSecondary.opacity(0.4))
                }
                .padding(16)
            }
            .buttonStyle(.plain)
            
            if isExpanded {
                VStack(alignment: .leading, spacing: 16) {
                    Rectangle()
                        .fill(dividerColor)
                        .frame(height: 1)
                    
                    Text(insight.summary)
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(textPrimary.opacity(0.8))
                        .lineSpacing(4)
                    
                    if !insight.newsHighlights.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("SOURCES")
                                .font(.system(size: 10, weight: .medium))
                                .tracking(1.5)
                                .foregroundStyle(textSecondary.opacity(0.6))
                            
                            ForEach(insight.newsHighlights) { news in
                                NewsLinkRow(
                                    news: news,
                                    textPrimary: textPrimary,
                                    textSecondary: textSecondary
                                )
                            }
                        }
                    }
                    
                    if let recommendation = insight.recommendation {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "lightbulb")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(.yellow.opacity(0.7))
                            
                            Text(recommendation)
                                .font(.system(size: 12, weight: .regular))
                                .foregroundStyle(textPrimary.opacity(0.7))
                                .lineSpacing(3)
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(Color.yellow.opacity(0.05))
                        )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(cardColor)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(dividerColor, lineWidth: 1)
                )
        )
    }
    
    private func formatValue(_ value: Double) -> String {
        if value >= 100000 {
            return String(format: "%.1fL", value / 100000)
        } else if value >= 1000 {
            return String(format: "%.1fK", value / 1000)
        }
        return String(format: "%.0f", value)
    }
}

// MARK: - Suggestion Row

private struct SuggestionRow: View {
    let suggestion: Suggestion
    let textPrimary: Color
    let textSecondary: Color
    let cardColor: Color
    let dividerColor: Color
    
    @State private var showDetail = false
    
    private var actionColor: Color {
        switch suggestion.actionType {
        case .buy: return .green
        case .sell: return .red
        case .hold: return .blue
        case .rebalance: return .orange
        case .watchlist: return .purple
        }
    }
    
    var body: some View {
        Button {
            showDetail = true
        } label: {
            HStack(spacing: 14) {
                // Action indicator
                Circle()
                    .fill(actionColor.opacity(0.6))
                    .frame(width: 8, height: 8)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(suggestion.title)
                        .font(.system(size: 14, weight: .regular))
                        .foregroundStyle(textPrimary)
                        .lineLimit(1)
                    
                    Text(suggestion.shortDescription)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(textSecondary)
                        .lineLimit(1)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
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
        .buttonStyle(.plain)
        .sheet(isPresented: $showDetail) {
            SuggestionDetailView(suggestion: suggestion)
        }
    }
}

// MARK: - News Link Row

private struct NewsLinkRow: View {
    let news: NewsHighlight
    let textPrimary: Color
    let textSecondary: Color
    
    var body: some View {
        Group {
            if let url = news.newsURL {
                Link(destination: url) {
                    newsContent
                }
            } else {
                newsContent
            }
        }
    }
    
    private var newsContent: some View {
        HStack(alignment: .top, spacing: 10) {
            Text("→")
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(textSecondary.opacity(0.4))
            
            VStack(alignment: .leading, spacing: 2) {
                Text(news.headline)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(news.newsURL != nil ? .blue.opacity(0.8) : textPrimary.opacity(0.7))
                    .lineLimit(2)
                
                if let source = news.source {
                    Text(source)
                        .font(.system(size: 10, weight: .regular))
                        .foregroundStyle(textSecondary.opacity(0.5))
                }
            }
            
            Spacer(minLength: 0)
            
            if news.newsURL != nil {
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.blue.opacity(0.5))
            }
        }
    }
}

#Preview {
    PortfolioView()
        .environmentObject(AppState(isAuthenticated: true, isSplashFinished: true))
}


