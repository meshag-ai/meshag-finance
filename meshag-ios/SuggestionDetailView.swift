import SwiftUI

struct SuggestionDetailView: View {
    let suggestion: Suggestion
    @Environment(\.dismiss) private var dismiss
    
    private let backgroundColor = Color(red: 0.06, green: 0.10, blue: 0.17)
    private let cardColor = Color(red: 0.09, green: 0.13, blue: 0.20)
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Action badge
                    actionBadge
                    
                    // Title
                    Text(suggestion.title)
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                    
                    // Short description
                    Text(suggestion.shortDescription)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.7))
                    
                    Divider()
                        .background(Color.white.opacity(0.1))
                    
                    // Detailed analysis
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Analysis", systemImage: "doc.text.magnifyingglass")
                            .font(.headline)
                            .foregroundStyle(.white)
                        
                        Text(suggestion.detailedAnalysis)
                            .font(.body)
                            .foregroundStyle(.white.opacity(0.85))
                            .lineSpacing(4)
                    }
                    
                    // Related holdings
                    if !suggestion.relatedHoldings.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Related Holdings", systemImage: "folder.fill")
                                .font(.headline)
                                .foregroundStyle(.white)
                            
                            FlowLayout(spacing: 8) {
                                ForEach(suggestion.relatedHoldings, id: \.self) { holding in
                                    Text(holding)
                                        .font(.caption)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(Color.blue.opacity(0.2))
                                        .foregroundStyle(.blue)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                            }
                        }
                    }
                    
                    // Sources
                    if !suggestion.sources.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Sources", systemImage: "link")
                                .font(.headline)
                                .foregroundStyle(.white)
                            
                            VStack(spacing: 8) {
                                ForEach(suggestion.sources) { source in
                                    SourceLinkRow(source: source)
                                }
                            }
                        }
                    }
                }
                .padding()
            }
            .background(backgroundColor.ignoresSafeArea())
            .navigationTitle("Suggestion")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarBackground(backgroundColor, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundStyle(.blue)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
    
    private var actionBadge: some View {
        HStack(spacing: 6) {
            Image(systemName: actionIcon)
                .font(.caption.bold())
            Text(actionText)
                .font(.caption.bold())
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(actionColor.opacity(0.2))
        .foregroundStyle(actionColor)
        .clipShape(RoundedRectangle(cornerRadius: 8))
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
    
    private let cardColor = Color(red: 0.09, green: 0.13, blue: 0.20)
    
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
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(source.headline)
                    .font(.subheadline)
                    .foregroundStyle(source.newsURL != nil ? .blue : .white.opacity(0.8))
                    .underline(source.newsURL != nil)
                    .multilineTextAlignment(.leading)
                
                if let sourceName = source.source {
                    Text(sourceName)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
            
            Spacer()
            
            if source.newsURL != nil {
                Image(systemName: "arrow.up.right.square")
                    .foregroundStyle(.blue.opacity(0.7))
            }
        }
        .padding(12)
        .background(cardColor)
        .clipShape(RoundedRectangle(cornerRadius: 10))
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

