import SwiftUI

struct LifeAspectDetailView: View {
    @ObservedObject var viewModel: MentalHealthViewModel
    let aspect: LifeAspect
    @Environment(\.appTheme) private var theme
    
    @State private var currentScore: Double
    @State private var refreshTask: Task<Void, Never>?
    private let originalScore: Double
    
    private var currentAspect: LifeAspect {
        viewModel.lifeAspects.first { $0.id == aspect.id } ?? aspect
    }
    
    private var screenBackground: Color {
        theme.backgroundColor ?? Color(uiColor: .systemBackground)
    }
    
    private var sectionBackground: Color {
        theme.sectionBackgroundColor ?? Color(uiColor: .secondarySystemBackground)
    }
    
    private var cardBackground: Color {
        theme.cardBackgroundColor ?? Color.gray.opacity(0.1)
    }
    
    init(viewModel: MentalHealthViewModel, aspect: LifeAspect) {
        self.viewModel = viewModel
        self.aspect = aspect
        self._currentScore = State(initialValue: aspect.score)
        self.originalScore = aspect.score
    }
    
    var body: some View {
        ZStack {
            screenBackground
                .ignoresSafeArea()
            ScrollView {
                VStack(spacing: 24) {
                    headerSection
                    descriptionSection
                    scoreSection
                    suggestionsSection
                }
                .padding()
                .padding(.bottom, 100)
            }
        }
        .navigationTitle(aspect.title)
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear {
            persistScoreAndRefreshSuggestionsIfNeeded()
        }
    }
    
    private var headerSection: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(theme.sectionBackgroundColor ?? Color(uiColor: .secondarySystemBackground))
                    .frame(width: 100, height: 100)
                
                Image(systemName: aspect.category.icon)
                    .symbolRenderingMode(.monochrome)
                    .font(.system(size: 50))
                    .foregroundColor(categoryColor)
            }
            
            Text(L10n.lifeAspectCategoryDisplayName(aspect.category.rawValue))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .tracking(1)
            
            Text(aspect.title)
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top)
    }
    
    private var descriptionSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.whyThisMatters())
                .font(.headline)
            
            Text(whyThisMattersText)
                .font(.body)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(sectionBackground)
        .cornerRadius(12)
    }
    
    private var whyThisMattersText: String {
        if let analysis = viewModel.currentAnalysis,
           let map = analysis.whyChangesByCategory,
           let text = map[aspect.category.rawValue],
           !text.isEmpty {
            return text
        }
        return L10n.whyItMattersText(for: aspect.category.rawValue)
    }
    
    private var scoreSection: some View {
        VStack(spacing: 20) {
            HStack {
                Text(L10n.currentScore())
                    .font(.headline)
                Spacer()
                Text("\(Int(currentScore))/10")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(categoryColor)
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Slider(value: $currentScore, in: 1...10, step: 1) {
                    Text("Score")
                } minimumValueLabel: {
                    Text("1")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } maximumValueLabel: {
                    Text("10")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .accentColor(categoryColor)
                .onChange(of: currentScore) { _, newScore in
                    viewModel.updateAspectScore(aspectId: aspect.id, newScore: newScore)
                    scheduleSuggestionsRefresh()
                }
                
                HStack {
                    Spacer()
                    Text(scoreInterpretation)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    Spacer()
                }
            }
            
            scoreGuide
        }
        .padding()
        .background(sectionBackground)
        .cornerRadius(12)
    }
    
    private var scoreGuide: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.scoreGuide())
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
            
            HStack(spacing: 12) {
                ScoreGuideItem(range: "1-3", description: L10n.critical(), color: .red)
                ScoreGuideItem(range: "4-6", description: L10n.needsWork(), color: .orange)
                ScoreGuideItem(range: "7-8", description: L10n.good(), color: .green)
                ScoreGuideItem(range: "9-10", description: L10n.excellent(), color: .blue)
            }
        }
        .padding(.top, 8)
    }
    
    private var suggestionsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "lightbulb.fill")
                    .foregroundStyle(.yellow)
                Text(L10n.actionSteps())
                    .font(.headline)
            }
            
            ForEach(Array(currentAspect.suggestions.enumerated()), id: \.element.id) { index, suggestion in
                SimpleSuggestionRow(
                    number: index + 1,
                    suggestion: suggestion,
                    color: categoryColor
                )
            }
            
            if currentAspect.suggestions.isEmpty {
                Text(L10n.noActionStepsYet())
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(sectionBackground)
                    .cornerRadius(8)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(sectionBackground)
        .cornerRadius(12)
    }
    
    private var categoryColor: Color {
        switch aspect.category.color {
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
    
    private var scoreInterpretation: String {
        switch Int(currentScore) {
        case 1...3: return L10n.scoreInterpretationLow()
        case 4...5: return L10n.scoreInterpretationMedium()
        case 6...7: return L10n.scoreInterpretationProgress()
        case 8: return L10n.scoreInterpretationGood()
        case 9...10: return L10n.scoreInterpretationExcellent()
        default: return ""
        }
    }

    private func scheduleSuggestionsRefresh() {
        refreshTask?.cancel()
        refreshTask = Task {
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                persistScoreAndRefreshSuggestionsIfNeeded()
            }
        }
    }
    
    private func persistScoreAndRefreshSuggestionsIfNeeded() {
        let newScore = currentScore
        if Int(newScore) == Int(originalScore) { return }
        
        Task {
            if let result = await viewModel.requestNextSuggestionsBatch(aspectId: aspect.id) {
                await MainActor.run {
                    viewModel.replaceSuggestionsForAspect(aspectId: aspect.id, with: result.tips)
                }
            }
        }
    }
}

struct ScoreGuideItem: View {
    let range: String
    let description: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Text(range)
                .font(.caption2)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            
            Text(description)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }
}

struct SimpleSuggestionRow: View {
    let number: Int
    let suggestion: SuggestionWithFeedback
    let color: Color
    
    private var isSwedish: Bool {
        (UserDefaults.standard.string(forKey: "app_language") ?? "sv") == "sv"
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    Circle()
                        .fill(color.opacity(0.2))
                        .frame(width: 32, height: 32)
                    
                    Text("\(number)")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(color)
                }
                
                Text(suggestion.text)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                
                Spacer(minLength: 0)
            }
            
            if let sourceId = suggestion.sourceId, let source = HealthTipBank.source(byId: sourceId) {
                Link(destination: source.url) {
                    HStack(spacing: 4) {
                        Image(systemName: "link")
                            .font(.caption2)
                        Text(isSwedish ? "Källa: \(source.title(isSwedish: true))" : "Source: \(source.title(isSwedish: false))")
                            .font(.caption)
                    }
                    .foregroundStyle(color.opacity(0.9))
                }
            }
        }
        .padding()
        .background(color.opacity(0.05))
        .cornerRadius(12)
    }
}

#Preview {
    NavigationView {
        LifeAspectDetailView(
            viewModel: MentalHealthViewModel(),
            aspect: LifeAspect(
                title: "Social Connection",
                description: "Your level of social interaction and connection with others",
                score: 6.0,
                suggestions: [
                    SuggestionWithFeedback(text: "Reach out to a friend or family member"),
                    SuggestionWithFeedback(text: "Join a local group or club"),
                    SuggestionWithFeedback(text: "Start with small social interactions")
                ],
                category: .socialInteraction
            )
        )
    }
}

