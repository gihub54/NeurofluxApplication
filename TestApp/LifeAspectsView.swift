import SwiftUI

struct LifeAspectsView: View {
    @ObservedObject var viewModel: MentalHealthViewModel
    @ObservedObject var calendarVM: CalendarViewModel
    @Environment(\.appTheme) private var theme
    @State private var showingAnalysisInput = false
    @State private var isSummaryExpanded = false
    var onOpenCalendarToDate: ((Date) -> Void)?
    var onOpenMoreMenu: (() -> Void)?
    
    // MARK: - Padding (adjust these to change spacing)
    private let scrollBottomPadding: CGFloat = 0
    private let gridSpacing: CGFloat = 16
    private let cardSpacing: CGFloat = 15
    
    init(viewModel: MentalHealthViewModel, calendarVM: CalendarViewModel? = nil, onOpenCalendarToDate: ((Date) -> Void)? = nil, onOpenMoreMenu: (() -> Void)? = nil) {
        self.viewModel = viewModel
        if let vm = calendarVM {
            self.calendarVM = vm
        } else {
            self.calendarVM = CalendarViewModel()
        }
        self.onOpenCalendarToDate = onOpenCalendarToDate
        self.onOpenMoreMenu = onOpenMoreMenu
    }
    
    let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]
    
    private var screenBackground: Color {
        theme.backgroundColor ?? Color(uiColor: .systemBackground)
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                if let analysis = viewModel.currentAnalysis {
                    if !calendarVM.upcomingEvents().isEmpty {
                        upcomingEventsWidget
                    }

                    overallSummarySection(analysis)
                    aspectsGrid
                } else {
                    emptyStateView
                }
            }
            .padding()
        }
        .scrollContentBackground(.hidden)
        .tabScreenContent(background: screenBackground)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .navigationTitle(L10n.lifeAspects())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                if viewModel.currentAnalysis != nil {
                    Button(action: {
                        showingAnalysisInput = true
                    }) {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
            if let onOpenMoreMenu {
                ToolbarItem(placement: .navigationBarTrailing) {
                    MoreMenuButton(action: onOpenMoreMenu)
                }
            }
        }
        .sheet(isPresented: $showingAnalysisInput) {
            AnalysisInputView(viewModel: viewModel)
                .themedView(theme)
        }
    }
    
    private var upcomingEventsWidget: some View {
        let accent = theme.accentColor ?? .blue
        let boxBg = theme.sectionBackgroundColor ?? Color(uiColor: .secondarySystemBackground)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "calendar.badge.clock")
                    .foregroundStyle(accent)
                Text(L10n.upcoming())
                    .font(.headline)
                Spacer()
            }
            
            ForEach(calendarVM.upcomingEvents(limit: 3)) { event in
                CompactEventRow(event: event)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        onOpenCalendarToDate?(event.startDate)
                    }
            }
        }
        .padding()
        .background(boxBg)
        .cornerRadius(16)
    }
    
    private func overallSummarySection(_ analysis: MentalHealthAnalysis) -> some View {
        let boxBg = theme.sectionBackgroundColor ?? Color(uiColor: .secondarySystemBackground)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "lightbulb.fill")
                    .foregroundStyle(.yellow)
                Text(L10n.overallSummary())
                    .font(.headline)
            }
            
            Text(analysis.overallSummary)
                .font(.body)
                .foregroundStyle(.secondary)
                .lineLimit(isSummaryExpanded ? nil : 3)
            
            Button(action: {
                withAnimation {
                    isSummaryExpanded.toggle()
                }
            }) {
                Text(isSummaryExpanded ? L10n.seeLess() : L10n.seeMore())
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(theme.accentColor ?? .blue)
            }
            .buttonStyle(.plain)
            
            Text("\(L10n.analyzed()) \(formatDate(analysis.createdAt))")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(boxBg)
        .cornerRadius(16)
    }
    
    private var aspectsGrid: some View {
        let aspects = viewModel.lifeAspects
        return VStack(spacing: gridSpacing) {
            ForEach(Array(stride(from: 0, to: aspects.count, by: 2)), id: \.self) { rowStart in
                HStack(spacing: cardSpacing) {
                    ForEach(0..<min(2, aspects.count - rowStart), id: \.self) { col in
                        let index = rowStart + col
                        if index < aspects.count {
                            let aspect = aspects[index]
                            NavigationLink(destination: LifeAspectDetailView(viewModel: viewModel, aspect: aspect)) {
                                AspectCard(aspect: aspect)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    if aspects.count - rowStart == 1 {
                        Spacer(minLength: 0)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 24) {
            Spacer()
            
            Image(systemName: "heart.text.square")
                .font(.system(size: 80))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.pink, .purple],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            
            VStack(spacing: 12) {
                Text(L10n.startYourJourney())
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text(L10n.shareThoughtsEmpty())
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            
            Button(action: {
                showingAnalysisInput = true
            }) {
                HStack {
                    Image(systemName: "sparkles")
                    Text(L10n.getStarted())
                        .fontWeight(.semibold)
                }
                .padding()
                .frame(maxWidth: 300)
                .background(theme.accentColor ?? .blue)
                .foregroundColor(.white)
                .cornerRadius(12)
            }
            
            Spacer()
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        formatter.locale = Locale(identifier: AppLanguage.current == .sv ? "sv_SE" : "en_US")
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

struct AspectCard: View {
    let aspect: LifeAspect
    @Environment(\.colorScheme) private var colorScheme
    
    // MARK: - Card layout (adjust these to change Life block spacing and padding)
    private let cardHeight: CGFloat = 180
    private let titleBlockMinHeight: CGFloat = 52
    private let cardInnerSpacing: CGFloat = 8
    private let cardBottomPadding: CGFloat = 20
    
    var body: some View {
        VStack(spacing: cardInnerSpacing) {
            Image(systemName: aspect.category.icon)
                .font(.system(size: 32))
                .foregroundColor(categoryColor)
                .padding(.top, 30)
            
            Text(aspect.title)
                .font(.headline)
                .foregroundColor(.primary)
                .multilineTextAlignment(.center)
                .lineLimit(3)
                .frame(minHeight: titleBlockMinHeight)
            
            ScoreIndicator(score: aspect.score)
            
            Text(scoreDescription)
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.bottom, cardBottomPadding)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .frame(height: cardHeight)
        .background(opaqueCategoryBackground)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
        .compositingGroup()
    }
    
    /// Opaque background so the card is not affected by parent tint or transparency. Darker in dark mode only.
    private var opaqueCategoryBackground: Color {
        if colorScheme == .dark {
            switch aspect.category.color {
            case "blue": return Color(red: 0.15, green: 0.22, blue: 0.35)
            case "green": return Color(red: 0.12, green: 0.28, blue: 0.20)
            case "purple": return Color(red: 0.22, green: 0.18, blue: 0.32)
            case "orange": return Color(red: 0.35, green: 0.22, blue: 0.12)
            case "indigo": return Color(red: 0.18, green: 0.18, blue: 0.32)
            case "pink": return Color(red: 0.35, green: 0.15, blue: 0.22)
            case "mint": return Color(red: 0.12, green: 0.30, blue: 0.28)
            case "teal": return Color(red: 0.12, green: 0.28, blue: 0.28)
            default: return Color(red: 0.15, green: 0.22, blue: 0.35)
            }
        }
        switch aspect.category.color {
        case "blue": return Color(red: 0.88, green: 0.93, blue: 1.0)
        case "green": return Color(red: 0.88, green: 0.96, blue: 0.90)
        case "purple": return Color(red: 0.93, green: 0.90, blue: 0.98)
        case "orange": return Color(red: 1.0, green: 0.94, blue: 0.88)
        case "indigo": return Color(red: 0.90, green: 0.91, blue: 0.98)
        case "pink": return Color(red: 1.0, green: 0.91, blue: 0.94)
        case "mint": return Color(red: 0.88, green: 0.98, blue: 0.97)
        case "teal": return Color(red: 0.88, green: 0.96, blue: 0.96)
        default: return Color(red: 0.88, green: 0.93, blue: 1.0)
        }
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
    
    private var scoreDescription: String {
        switch aspect.score {
        case 1...3: return L10n.needsAttention()
        case 4...6: return L10n.roomForGrowth()
        case 7...8: return L10n.doingWell()
        case 9...10: return L10n.excellent()
        default: return ""
        }
    }
}

struct ScoreIndicator: View {
    let score: Double
    
    var body: some View {
        HStack(spacing: 4) {
            Text("\(Int(score))")
                .font(.title)
                .fontWeight(.bold)
            
            Text("/10")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

struct CompactEventRow: View {
    let event: CalendarEvent
    
    var body: some View {
        HStack(spacing: 12) {
            if !event.category.icon.isEmpty {
                Image(systemName: event.category.icon)
                    .font(.callout)
                    .foregroundColor(categoryColor)
                    .frame(width: 24)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(event.title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                HStack(spacing: 8) {
                    Text(formatDate(event.startDate))
                    Text("•")
                    Text(formatTime(event.startDate))
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
    }
    
    private var categoryColor: Color {
        switch event.category.color {
        case "purple": return .purple
        case "blue": return .blue
        case "green": return .green
        case "orange": return .orange
        case "pink": return .pink
        case "gray": return .gray
        default: return .blue
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: AppLanguage.current == .sv ? "sv_SE" : "en_US")
        if Calendar.current.isDateInToday(date) {
            return L10n.today()
        } else if Calendar.current.isDateInTomorrow(date) {
            return L10n.tomorrow()
        } else {
            formatter.dateFormat = "MMM d"
            return formatter.string(from: date)
        }
    }
    
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

#Preview {
    LifeAspectsView(viewModel: MentalHealthViewModel())
}

