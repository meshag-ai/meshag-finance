import SwiftUI

struct PortfolioView: View {
    @EnvironmentObject var appState: AppState

    private let backgroundColor = Color(red: 0.06, green: 0.10, blue: 0.17)
    private let cardColor = Color(red: 0.09, green: 0.13, blue: 0.20)
    private let accent = Color.blue

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    header
                    totalBalanceCard
                    dailyBriefingCard
                    holdingsSection
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(backgroundColor.ignoresSafeArea())
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarBackground(backgroundColor, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Text("Overview")
                        .font(.headline)
                        .foregroundStyle(.white.opacity(0.9))
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        appState.signOut()
                    } label: {
                        Image(systemName: "person.crop.circle.badge.xmark")
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    .accessibilityLabel("Sign out")
                }
            }
        }
    }

    // MARK: - Components

    private var header: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(cardColor)
                Image(systemName: "person.fill")
                    .foregroundStyle(.white.opacity(0.9))
            }
            .frame(width: 36, height: 36)

            VStack(alignment: .leading, spacing: 2) {
                Text("Welcome back")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
                Text("Alex Morgan")
                    .font(.headline)
                    .foregroundStyle(.white)
            }
            Spacer()
            Image(systemName: "bell.badge.fill")
                .foregroundStyle(.white.opacity(0.9))
        }
    }

    private var totalBalanceCard: some View {
        VStack(spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Total Balance")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                    Text("$14,250.00")
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    HStack(spacing: 8) {
                        Label("+ $450.20", systemImage: "arrow.up.right")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.green)
                            .labelStyle(.titleAndIcon)
                        Text("Today's Profit")
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.6))
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: "chart.line.uptrend.xyaxis")
                            .font(.caption.bold())
                        Text("+3.2%")
                            .font(.caption.bold())
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(Color.green.opacity(0.15))
                    .foregroundStyle(.green)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                    Button {
                        // Add Asset action
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "plus")
                            Text("Add Asset")
                        }
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(accent)
                }
            }
        }
        .padding(16)
        .background(cardColor)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: .black.opacity(0.25), radius: 12, x: 0, y: 8)
    }

    private var dailyBriefingCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Daily Briefing")
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                Text("AAPL")
                    .font(.caption.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.blue.opacity(0.2))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .foregroundStyle(.blue)
            }
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(cardColor)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Apple announces revolutionary new chip architecture for growth")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                    Text("Market reacts positively as analysts update targets.")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.7))
                }
                .padding(12)
            }
            .frame(height: 110)
        }
        .padding(16)
        .background(cardColor)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: .black.opacity(0.25), radius: 12, x: 0, y: 8)
    }

    private var holdingsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Your Holdings")
                .font(.headline)
                .foregroundStyle(.white)
                .padding(.horizontal, 4)

            VStack(spacing: 10) {
                HoldingRow(ticker: "TSLA", name: "Tesla Inc.", changeColor: .green, value: "$240.00", change: "+2.0%", tag: nil)
                HoldingRow(ticker: "GLB", name: "Global Blue", changeColor: .green, value: "$56.21", change: "+1.4%", tag: "MF")
                HoldingRow(ticker: "NVDA", name: "NVIDIA", changeColor: .green, value: "$540.12", change: "+0.8%", tag: nil)
                HoldingRow(ticker: "TCHG", name: "Tech Grwth", changeColor: .red, value: "$320.55", change: "-1.2%", tag: nil)
                HoldingRow(ticker: "AAPL", name: "Apple Inc.", changeColor: .green, value: "$180.00", change: "+0.5%", tag: nil)
            }
        }
    }
}

private struct HoldingRow: View {
    let ticker: String
    let name: String
    let changeColor: Color
    let value: String
    let change: String
    let tag: String?

    private let cardColor = Color(red: 0.09, green: 0.13, blue: 0.20)

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(cardColor)
                Text(ticker)
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
            }
            .frame(width: 52, height: 52)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    if let tag = tag {
                        Text(tag)
                            .font(.caption2.bold())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(Color.blue.opacity(0.2))
                            .foregroundStyle(.blue)
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    }
                }
                Text(value)
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.7))
            }
            Spacer()
            Text(change)
                .font(.subheadline.bold())
                .foregroundStyle(changeColor)
        }
        .padding(12)
        .background(cardColor)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 6)
    }
}

#Preview {
    PortfolioView()
        .environmentObject(AppState(isAuthenticated: true, isSplashFinished: true))
}
