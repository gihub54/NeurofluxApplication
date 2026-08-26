import SwiftUI

struct InsightsView: View {
    @ObservedObject var viewModel: InsightsViewModel
    var onOpenMoreMenu: (() -> Void)?
    @Environment(\.appTheme) private var theme
    @State private var fadingOutAdjustmentId: UUID?
    
    private let applyFadeDuration: Double = 0.5
    
    private var screenBackground: Color {
        theme.backgroundColor ?? Color(uiColor: .systemBackground)
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                stressPatternInsightsSection
                actionableTipsSection
                lifeBlockAdjustmentsSection
            }
            .padding()
        }
        .scrollContentBackground(.hidden)
        .tabScreenContent(background: screenBackground)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .navigationTitle(L10n.insights())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let onOpenMoreMenu {
                ToolbarItem(placement: .navigationBarTrailing) {
                    MoreMenuButton(action: onOpenMoreMenu)
                }
            }
        }
        .onAppear {
            viewModel.refresh()
        }
    }
    
    private var stressPatternInsightsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .foregroundStyle(.orange)
                Text(L10n.stressPatternInsights())
                    .font(.title3)
                    .fontWeight(.bold)
            }
            
            if viewModel.stressInsights.isEmpty {
                placeholderCard(message: L10n.insightsPlaceholder())
            } else {
                ForEach(viewModel.stressInsights) { insight in
                    InsightCard(insight: insight)
                }
            }
        }
    }
    
    private var actionableTipsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                Text(L10n.actionableTips())
                    .font(.title3)
                    .fontWeight(.bold)
            }
            
            if viewModel.actionableTips.isEmpty {
                placeholderCard(message: L10n.actionableTipsPlaceholder())
            } else {
                ForEach(viewModel.actionableTips) { tip in
                    ActionableTipCard(tip: tip)
                }
            }
        }
    }
    
    private var lifeBlockAdjustmentsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "star.fill")
                    .foregroundStyle(.purple)
                Text(L10n.suggestedLifeBlockAdjustments())
                    .font(.title3)
                    .fontWeight(.bold)
            }
            
            ForEach(viewModel.lifeBlockAdjustments) { adjustment in
                LifeBlockAdjustmentCard(
                    adjustment: adjustment,
                    isFadingOut: fadingOutAdjustmentId == adjustment.id,
                    onApply: {
                        withAnimation(.easeOut(duration: applyFadeDuration)) {
                            fadingOutAdjustmentId = adjustment.id
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + applyFadeDuration) {
                            viewModel.applyAdjustment(adjustment)
                            fadingOutAdjustmentId = nil
                        }
                    }
                )
            }
        }
    }
    
    private func placeholderCard(message: String) -> some View {
        let boxBackground = theme.sectionBackgroundColor ?? theme.cardBackgroundColor ?? Color(uiColor: .secondarySystemBackground)
        return Text(message)
            .font(.body)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(boxBackground)
            .cornerRadius(12)
    }
}

struct InsightCard: View {
    let insight: StressInsight
    @Environment(\.appTheme) private var theme
    
    private var boxBackground: Color {
        theme.sectionBackgroundColor ?? theme.cardBackgroundColor ?? Color(uiColor: .secondarySystemBackground)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                ZStack {
                    Circle()
                        .fill(Color.orange.opacity(0.2))
                        .frame(width: 32, height: 32)
                    
                    Image(systemName: "lightbulb.fill")
                        .foregroundColor(.orange)
                        .font(.system(size: 16))
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.insightNumber(insight.number))
                        .font(.headline)
                        .foregroundColor(.orange)
                    
                    Text(insight.text)
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(boxBackground)
        .cornerRadius(12)
    }
}

struct ActionableTipCard: View {
    let tip: ActionableTip
    @Environment(\.appTheme) private var theme
    
    private var boxBackground: Color {
        theme.sectionBackgroundColor ?? theme.cardBackgroundColor ?? Color(uiColor: .secondarySystemBackground)
    }
    
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(tip.color.opacity(0.2))
                    .frame(width: 40, height: 40)
                
                Image(systemName: tip.icon)
                    .font(.title2)
                    .foregroundColor(tip.color)
                    .symbolRenderingMode(.hierarchical)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(tip.title)
                    .font(.headline)
                
                Text(tip.description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            Spacer(minLength: 0)
        }
        .padding()
        .background(boxBackground)
        .cornerRadius(12)
    }
}

struct LifeBlockAdjustmentCard: View {
    let adjustment: LifeBlockAdjustment
    var isFadingOut: Bool = false
    let onApply: () -> Void
    @Environment(\.appTheme) private var theme
    
    private var isSwedish: Bool {
        (UserDefaults.standard.string(forKey: "app_language") ?? "sv") == "sv"
    }
    
    private var boxBackground: Color {
        theme.sectionBackgroundColor ?? theme.cardBackgroundColor ?? Color(uiColor: .secondarySystemBackground)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(adjustment.aspectTitle)
                    .font(.title3)
                    .fontWeight(.bold)
                
                Spacer()
            }
            
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.currentLabel())
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    HStack(spacing: 4) {
                        Text("\(Int(adjustment.currentScore))")
                            .font(.title)
                            .fontWeight(.bold)
                            .foregroundColor(scoreColor(adjustment.currentScore))
                        
                        Image(systemName: "arrow.down")
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
                
                Image(systemName: "arrow.right")
                    .foregroundStyle(.secondary)
                    .font(.title3)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.suggestedLabel())
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    HStack(spacing: 4) {
                        Text("\(Int(adjustment.suggestedScore))")
                            .font(.title)
                            .fontWeight(.bold)
                            .foregroundColor(scoreColor(adjustment.suggestedScore))
                        
                        Image(systemName: "arrow.up")
                            .foregroundColor(.green)
                            .font(.caption)
                    }
                }
            }
            
            Divider()
            
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                        .font(.caption)
                    Text(L10n.whyThisChange())
                        .font(.headline)
                }
                
                Text(adjustment.whyThisChange)
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
            
            Divider()
            
            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.actionStepsLabel())
                    .font(.headline)
                
                ForEach(Array(adjustment.actionSteps.enumerated()), id: \.element.id) { index, step in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .top, spacing: 8) {
                            Text("\(index + 1).")
                                .fontWeight(.semibold)
                                .foregroundColor(categoryColor)
                            
                            Text(step.text)
                                .font(.body)
                                .foregroundStyle(.primary)
                            
                            Spacer(minLength: 0)
                        }
                        
                        if let sourceId = step.sourceId, let source = HealthTipBank.source(byId: sourceId) {
                            Link(destination: source.url) {
                                HStack(spacing: 4) {
                                    Image(systemName: "link")
                                        .font(.caption2)
                                    Text(isSwedish ? "Källa: \(source.title(isSwedish: true))" : "Source: \(source.title(isSwedish: false))")
                                        .font(.caption)
                                }
                                .foregroundColor(categoryColor.opacity(0.9))
                            }
                            .padding(.leading, 24)
                        }
                    }
                }
            }
            
            Button(action: onApply) {
                HStack {
                    Image(systemName: adjustment.isApplied ? "checkmark.circle.fill" : "plus.circle.fill")
                    Text(adjustment.isApplied ? L10n.applied() : L10n.applySuggestion())
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(adjustment.isApplied ? Color.green : categoryColor)
                .foregroundColor(.white)
                .cornerRadius(12)
            }
            .disabled(adjustment.isApplied)
            
            if adjustment.isApplied {
                Text(L10n.applySuggestionFooter())
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding()
        .background(boxBackground)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(categoryColor.opacity(0.3), lineWidth: 1)
        )
        .opacity(isFadingOut ? 0 : 1)
        .animation(.easeOut(duration: 0.5), value: isFadingOut)
    }
    
    private var categoryColor: Color {
        switch adjustment.category.color {
        case "blue": return .blue
        case "green": return .green
        case "purple": return .purple
        case "orange": return .orange
        case "indigo": return .indigo
        case "pink": return .pink
        case "mint": return Color(red: 0.0, green: 0.78, blue: 0.75)
        case "teal": return .teal
        default: return .blue
        }
    }
    
    private func scoreColor(_ score: Double) -> Color {
        switch score {
        case 1...3: return .red
        case 4...6: return .orange
        case 7...8: return .green
        case 9...10: return .blue
        default: return .gray
        }
    }
}

#Preview {
    InsightsView(viewModel: InsightsViewModel(mentalHealthVM: MentalHealthViewModel()))
}


