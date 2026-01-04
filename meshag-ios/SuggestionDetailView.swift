import SwiftUI

struct SuggestionDetailView: View {
    let suggestion: Suggestion
    @Environment(\.dismiss) private var dismiss
    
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
                
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 32) {
                        // Header
                        header
                        
                        // Title section
                        titleSection
                        
                        // Analysis
                        analysisSection
                        
                        // Related holdings
                        if !suggestion.relatedHoldings.isEmpty {
                            holdingsSection
                        }
                        
                        // Sources
                        if !suggestion.sources.isEmpty {
                            sourcesSection
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 16)
                    .padding(.bottom, 48)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
    }
    
    // MARK: - Header
    
    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("SUGGESTION")
                    .font(.system(size: 11, weight: .medium))
                    .tracking(3)
                    .foregroundStyle(textSecondary)
                
                Text("Details")
                    .font(.system(size: 20, weight: .light))
                    .tracking(0.5)
                    .foregroundStyle(textPrimary)
            }
            
            Spacer()
            
            Button {
                dismiss()
            } label: {
                Text("Done")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(textPrimary.opacity(0.7))
            }
        }
    }
    
    // MARK: - Title Section
    
    private var titleSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Action badge
            HStack(spacing: 6) {
                Circle()
                    .fill(actionColor.opacity(0.8))
                    .frame(width: 6, height: 6)
                
                Text(actionText)
                    .font(.system(size: 10, weight: .medium))
                    .tracking(1.5)
                    .foregroundStyle(actionColor.opacity(0.8))
            }
            
            Text(suggestion.title)
                .font(.system(size: 24, weight: .light))
                .tracking(0.5)
                .foregroundStyle(textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            
            Text(suggestion.shortDescription)
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(textSecondary)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    // MARK: - Analysis Section
    
    private var analysisSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("ANALYSIS")
                .font(.system(size: 11, weight: .medium))
                .tracking(2)
                .foregroundStyle(textSecondary.opacity(0.6))
            
            Text(suggestion.detailedAnalysis)
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(textPrimary.opacity(0.85))
                .lineSpacing(6)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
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
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    // MARK: - Holdings Section
    
    private var holdingsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("RELATED HOLDINGS")
                .font(.system(size: 11, weight: .medium))
                .tracking(2)
                .foregroundStyle(textSecondary.opacity(0.6))
            
            // Use LazyVGrid instead of FlowLayout for better overflow handling
            LazyVGrid(columns: [
                GridItem(.adaptive(minimum: 80, maximum: 200), spacing: 8)
            ], alignment: .leading, spacing: 8) {
                ForEach(suggestion.relatedHoldings, id: \.self) { holding in
                    Text(holding)
                        .font(.system(size: 12, weight: .regular))
                        .tracking(0.5)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(cardColor)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .stroke(dividerColor, lineWidth: 1)
                                )
                        )
                        .foregroundStyle(textPrimary.opacity(0.8))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    // MARK: - Sources Section
    
    private var sourcesSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("SOURCES")
                .font(.system(size: 11, weight: .medium))
                .tracking(2)
                .foregroundStyle(textSecondary.opacity(0.6))
            
            VStack(spacing: 8) {
                ForEach(suggestion.sources) { source in
                    SourceLinkRow(
                        source: source,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                        cardColor: cardColor,
                        dividerColor: dividerColor
                    )
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    // MARK: - Helpers
    
    private var actionText: String {
        switch suggestion.actionType {
        case .buy: return "BUY"
        case .sell: return "SELL"
        case .hold: return "HOLD"
        case .rebalance: return "REBALANCE"
        case .watchlist: return "WATCHLIST"
        }
    }
    
    private var actionColor: Color {
        switch suggestion.actionType {
        case .buy: return .green
        case .sell: return .red
        case .hold: return .blue
        case .rebalance: return .orange
        case .watchlist: return .purple
        }
    }
}

// MARK: - Source Link Row

private struct SourceLinkRow: View {
    let source: NewsHighlight
    let textPrimary: Color
    let textSecondary: Color
    let cardColor: Color
    let dividerColor: Color
    
    var body: some View {
        Group {
            if let url = source.newsURL {
                Link(destination: url) {
                    content
                }
            } else {
                content
            }
        }
    }
    
    private var content: some View {
        HStack(alignment: .top, spacing: 14) {
            Text("→")
                .font(.system(size: 12, weight: .regular))
                .foregroundStyle(textSecondary.opacity(0.4))
            
            VStack(alignment: .leading, spacing: 4) {
                Text(source.headline)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(source.newsURL != nil ? .blue.opacity(0.8) : textPrimary.opacity(0.8))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                
                if let sourceName = source.source {
                    Text(sourceName)
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(textSecondary.opacity(0.5))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            if source.newsURL != nil {
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.blue.opacity(0.5))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(cardColor)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(dividerColor, lineWidth: 1)
                )
        )
    }
}

// MARK: - Flow Layout for Tags

struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = FlowResult(in: proposal.width ?? 0, subviews: subviews, spacing: spacing)
        return result.size
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = FlowResult(in: bounds.width, subviews: subviews, spacing: spacing)
        for (index, subview) in subviews.enumerated() {
            subview.place(at: CGPoint(x: bounds.minX + result.positions[index].x,
                                       y: bounds.minY + result.positions[index].y),
                         proposal: .unspecified)
        }
    }
    
    struct FlowResult {
        var size: CGSize = .zero
        var positions: [CGPoint] = []
        
        init(in maxWidth: CGFloat, subviews: Subviews, spacing: CGFloat) {
            var x: CGFloat = 0
            var y: CGFloat = 0
            var rowHeight: CGFloat = 0
            
            for subview in subviews {
                let size = subview.sizeThatFits(.unspecified)
                
                if x + size.width > maxWidth && x > 0 {
                    x = 0
                    y += rowHeight + spacing
                    rowHeight = 0
                }
                
                positions.append(CGPoint(x: x, y: y))
                rowHeight = max(rowHeight, size.height)
                x += size.width + spacing
                
                self.size.width = max(self.size.width, x)
            }
            
            self.size.height = y + rowHeight
        }
    }
}

#Preview {
    SuggestionDetailView(
        suggestion: Suggestion(
            title: "Consider Rebalancing Tech Holdings",
            shortDescription: "Your tech allocation is higher than recommended for current market conditions.",
            detailedAnalysis: "Based on current market analysis, technology stocks are facing headwinds due to rising interest rates and regulatory concerns. Your portfolio has a 45% allocation to technology, which is significantly higher than the recommended 25-30% for a balanced portfolio.\n\nThe recent earnings reports from major tech companies have shown slowing growth, and the sector is expected to face continued pressure in the near term. Consider gradually reducing your tech exposure and diversifying into defensive sectors like healthcare and consumer staples.",
            actionType: .rebalance,
            relatedHoldings: ["AAPL", "GOOGL", "MSFT"],
            sources: [
                NewsHighlight(headline: "Tech stocks face headwinds amid rate hikes", source: "Reuters", url: "https://reuters.com/example", sentiment: "negative"),
                NewsHighlight(headline: "Analysts recommend diversification", source: "Bloomberg", url: "https://bloomberg.com/example", sentiment: "neutral")
            ],
            priority: 1
        )
    )
}
