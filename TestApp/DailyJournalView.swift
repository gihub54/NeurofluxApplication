import SwiftUI

struct DailyJournalView: View {
    @ObservedObject var viewModel: DailyJournalViewModel
    var onOpenMoreMenu: (() -> Void)?
    @Environment(\.appTheme) private var theme
    @State private var showingAddEntry = false
    @State private var editingEntry: DailyEntry?
    
    // MARK: - Padding (adjust to change bottom padding)
    private let scrollBottomPadding: CGFloat = 0
    
    init(viewModel: DailyJournalViewModel? = nil, onOpenMoreMenu: (() -> Void)? = nil) {
        if let vm = viewModel {
            self.viewModel = vm
        } else {
            self.viewModel = DailyJournalViewModel()
        }
        self.onOpenMoreMenu = onOpenMoreMenu
    }
    
    private var screenBackground: Color {
        theme.backgroundColor ?? Color(uiColor: .systemBackground)
    }
    
    private var sectionBackground: Color {
        theme.sectionBackgroundColor ?? Color(uiColor: .secondarySystemBackground)
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                if !viewModel.entries.isEmpty {
                    statsSection
                    entriesSection
                } else {
                    emptyStateView
                }
            }
            .padding()
        }
        .scrollContentBackground(.hidden)
        .tabScreenContent(background: screenBackground)
        .compositingGroup()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .navigationTitle(L10n.dailyJournal())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Button(action: {
                    showingAddEntry = true
                }) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.primary)
                }
                if let onOpenMoreMenu {
                    MoreMenuButton(action: onOpenMoreMenu)
                }
            }
        }
        .sheet(isPresented: $showingAddEntry) {
            AddEntryView(viewModel: viewModel)
        }
        .sheet(item: $editingEntry) { entry in
            EditEntryView(viewModel: viewModel, entry: entry)
        }
    }
    
    private var statsSection: some View {
        VStack(spacing: 16) {
            HStack(spacing: 16) {
                StatCard(
                    title: L10n.sevenDayAverage(),
                    value: String(format: "%.1f", viewModel.getAverageMood(for: 7)),
                    icon: "heart.fill",
                    color: .pink
                )
                
                StatCard(
                    title: L10n.trend(),
                    value: moodTrendDescription,
                    icon: viewModel.getMoodTrend().icon,
                    color: moodTrendColor
                )
            }
            
            Text(L10n.totalEntries(viewModel.entries.count))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
    
    private var entriesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.recentEntries())
                .font(.headline)
            
            ForEach(viewModel.entries) { entry in
                Button(action: {
                    editingEntry = entry
                }) {
                    EntryCard(entry: entry)
                }
                .buttonStyle(.plain)
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 24) {
            Spacer()
            
            Image(systemName: "book.pages")
                .font(.system(size: 80))
                .foregroundStyle(
                    LinearGradient(
                        colors: [theme.accentColor ?? .blue, (theme.accentColor ?? .blue).opacity(0.7)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            
            VStack(spacing: 12) {
                Text(L10n.startYourDailyJournal())
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text(L10n.trackMoodThoughts())
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            
            Button(action: {
                showingAddEntry = true
            }) {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text(L10n.addFirstEntry())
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
    
    private var moodTrendColor: Color {
        switch viewModel.getMoodTrend() {
        case .improving: return .green
        case .stable: return .blue
        case .declining: return .orange
        }
    }
    
    private var moodTrendDescription: String {
        switch viewModel.getMoodTrend() {
        case .improving: return L10n.moodTrendImproving()
        case .stable: return L10n.moodTrendStable()
        case .declining: return L10n.moodTrendDeclining()
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    @Environment(\.appTheme) private var theme
    
    private var cardBackground: Color {
        theme.sectionBackgroundColor ?? Color(uiColor: .secondarySystemBackground)
    }
    
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
            
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(cardBackground)
        .cornerRadius(16)
        .compositingGroup()
    }
}

struct EntryCard: View {
    let entry: DailyEntry
    @Environment(\.appTheme) private var theme
    
    private var cardBackground: Color {
        theme.sectionBackgroundColor ?? Color(uiColor: .secondarySystemBackground)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(formatDate(entry.date))
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    
                    Text(formatTime(entry.date))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                HStack(spacing: 4) {
                    Image(systemName: moodIcon)
                        .foregroundColor(moodColor)
                    
                    Text("\(Int(entry.moodScore))/10")
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(moodColor)
                }
            }
            
            if !entry.comment.isEmpty {
                Text(entry.comment)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(moodColor.opacity(0.4), lineWidth: 1)
        )
        .compositingGroup()
    }
    
    private var moodColor: Color {
        switch entry.moodScore {
        case 1...3: return .red
        case 4...5: return .orange
        case 6...7: return .yellow
        case 8...9: return .green
        case 10: return .blue
        default: return .gray
        }
    }
    
    private var moodIcon: String {
        switch entry.moodScore {
        case 1...3: return "cloud.rain.fill"
        case 4...5: return "cloud.sun.fill"
        case 6...7: return "sun.max.fill"
        case 8...10: return "sun.max.circle.fill"
        default: return "circle.fill"
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: AppLanguage.current == .sv ? "sv_SE" : "en_US")
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        
        if Calendar.current.isDateInToday(date) {
            return L10n.today()
        } else if Calendar.current.isDateInYesterday(date) {
            return L10n.yesterday()
        } else {
            return formatter.string(from: date)
        }
    }
    
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

struct AddEntryView: View {
    @ObservedObject var viewModel: DailyJournalViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appTheme) private var theme
    
    private var sheetBackground: Color {
        theme.backgroundColor ?? Color(uiColor: .systemGroupedBackground)
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                sheetBackground
                    .ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 24) {
                        headerSection
                        moodSection
                        commentSection
                        addButton
                    }
                    .padding()
                }
            }
            .navigationTitle(L10n.newEntryNav())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.cancel()) {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: currentMoodIcon)
                .font(.system(size: 60))
                .foregroundColor(currentMoodColor)
            
            Text(L10n.howAreYouFeeling())
                .font(.title2)
                .fontWeight(.semibold)
            
            Text(currentMoodDescription)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top)
    }
    
    private var moodSection: some View {
        VStack(spacing: 12) {
            HStack {
                Text(L10n.moodScore())
                    .font(.headline)
                Spacer()
                Text("\(Int(viewModel.newMoodScore))/10")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(currentMoodColor)
            }
            
            Slider(value: $viewModel.newMoodScore, in: 1...10, step: 1) {
                Text(L10n.moodLabel())
            } minimumValueLabel: {
                VStack {
                    Image(systemName: "cloud.rain.fill")
                        .foregroundColor(.red)
                    Text("1")
                        .font(.caption)
                }
            } maximumValueLabel: {
                VStack {
                    Image(systemName: "sun.max.circle.fill")
                        .foregroundColor(theme.accentColor ?? .blue)
                    Text("10")
                        .font(.caption)
                }
            }
            .tint(currentMoodColor)
        }
        .padding()
        .background(theme.sectionBackgroundColor ?? Color(uiColor: .secondarySystemBackground))
        .cornerRadius(12)
    }
    
    private var commentSection: some View {
        let notesBackground = theme.sectionBackgroundColor ?? Color(uiColor: .secondarySystemBackground)
        return VStack(alignment: .leading, spacing: 8) {
            Text(L10n.notesPlaceholder())
                .font(.headline)
            
            TextEditor(text: $viewModel.newComment)
                .frame(minHeight: 120)
                .padding(8)
                .scrollContentBackground(.hidden)
                .background(notesBackground)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                )
        }
    }
    
    private var addButton: some View {
        Button(action: {
            viewModel.addEntry()
            dismiss()
        }) {
            HStack {
                Image(systemName: "checkmark.circle.fill")
                Text(L10n.saveEntry())
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(theme.accentColor ?? .blue)
            .foregroundColor(.white)
            .cornerRadius(12)
        }
    }
    
    private var currentMoodColor: Color {
        switch viewModel.newMoodScore {
        case 1...3: return .red
        case 4...5: return .orange
        case 6...7: return .yellow
        case 8...9: return .green
        case 10: return theme.accentColor ?? .blue
        default: return .gray
        }
    }
    
    private var currentMoodIcon: String {
        switch viewModel.newMoodScore {
        case 1...3: return "cloud.rain.fill"
        case 4...5: return "cloud.sun.fill"
        case 6...7: return "sun.max.fill"
        case 8...10: return "sun.max.circle.fill"
        default: return "circle.fill"
        }
    }
    
    private var currentMoodDescription: String {
        switch Int(viewModel.newMoodScore) {
        case 1...2: return "Having a really tough time"
        case 3...4: return "Struggling today"
        case 5...6: return "Feeling okay"
        case 7...8: return "Feeling good"
        case 9...10: return "Feeling great!"
        default: return ""
        }
    }
}

struct EditEntryView: View {
    @ObservedObject var viewModel: DailyJournalViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appTheme) private var theme
    
    let entry: DailyEntry
    @State private var moodScore: Double
    @State private var comment: String
    @State private var showingDeleteAlert = false
    
    init(viewModel: DailyJournalViewModel, entry: DailyEntry) {
        self.viewModel = viewModel
        self.entry = entry
        self._moodScore = State(initialValue: entry.moodScore)
        self._comment = State(initialValue: entry.comment)
    }
    
    private var sheetBackground: Color {
        theme.backgroundColor ?? Color(uiColor: .systemGroupedBackground)
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                sheetBackground
                    .ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 24) {
                        headerSection
                        moodSection
                        commentSection
                        saveButton
                        deleteButton
                    }
                    .padding()
                }
            }
            .navigationTitle(L10n.editEntry())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.cancel()) {
                        dismiss()
                    }
                }
            }
            .alert(L10n.deleteEntryConfirm(), isPresented: $showingDeleteAlert) {
                Button(L10n.cancel(), role: .cancel) {}
                Button(L10n.delete(), role: .destructive) {
                    viewModel.deleteEntry(entry)
                    dismiss()
                }
            } message: {
                Text(L10n.deleteEventMessage())
            }
        }
    }
    
    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: currentMoodIcon)
                .font(.system(size: 60))
                .foregroundColor(currentMoodColor)
            
            Text(L10n.howAreYouFeeling())
                .font(.title2)
                .fontWeight(.semibold)
            
            Text(currentMoodDescription)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            
            Text(formatDate(entry.date))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.top)
    }
    
    private var moodSection: some View {
        VStack(spacing: 12) {
            HStack {
                Text(L10n.moodScore())
                    .font(.headline)
                Spacer()
                Text("\(Int(moodScore))/10")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(currentMoodColor)
            }
            
            Slider(value: $moodScore, in: 1...10, step: 1) {
                Text(L10n.moodLabel())
            } minimumValueLabel: {
                VStack {
                    Image(systemName: "cloud.rain.fill")
                        .foregroundColor(.red)
                    Text("1")
                        .font(.caption)
                }
            } maximumValueLabel: {
                VStack {
                    Image(systemName: "sun.max.circle.fill")
                        .foregroundColor(theme.accentColor ?? .blue)
                    Text("10")
                        .font(.caption)
                }
            }
            .tint(currentMoodColor)
        }
        .padding()
        .background(theme.sectionBackgroundColor ?? Color(uiColor: .secondarySystemBackground))
        .cornerRadius(12)
    }
    
    private var commentSection: some View {
        let notesBackground = theme.sectionBackgroundColor ?? Color(uiColor: .secondarySystemBackground)
        return VStack(alignment: .leading, spacing: 8) {
            Text(L10n.notesPlaceholder())
                .font(.headline)
            
            TextEditor(text: $comment)
                .frame(minHeight: 120)
                .padding(8)
                .scrollContentBackground(.hidden)
                .background(notesBackground)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                )
        }
    }
    
    private var saveButton: some View {
        Button(action: {
            let updatedEntry = DailyEntry(
                id: entry.id,
                date: entry.date,
                moodScore: moodScore,
                comment: comment
            )
            viewModel.updateEntry(updatedEntry)
            dismiss()
        }) {
            HStack {
                Image(systemName: "checkmark.circle.fill")
                Text(L10n.saveChanges())
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(theme.accentColor ?? .blue)
            .foregroundColor(.white)
            .cornerRadius(12)
        }
    }
    
    private var deleteButton: some View {
        Button(action: {
            showingDeleteAlert = true
        }) {
            HStack {
                Image(systemName: "trash.fill")
                Text(L10n.deleteEntry())
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.red.opacity(0.1))
            .foregroundColor(.red)
            .cornerRadius(12)
        }
    }
    
    private var currentMoodColor: Color {
        switch moodScore {
        case 1...3: return .red
        case 4...5: return .orange
        case 6...7: return .yellow
        case 8...9: return .green
        case 10: return theme.accentColor ?? .blue
        default: return .gray
        }
    }
    
    private var currentMoodIcon: String {
        switch moodScore {
        case 1...3: return "cloud.rain.fill"
        case 4...5: return "cloud.sun.fill"
        case 6...7: return "sun.max.fill"
        case 8...10: return "sun.max.circle.fill"
        default: return "circle.fill"
        }
    }
    
    private var currentMoodDescription: String {
        switch Int(moodScore) {
        case 1...2: return L10n.moodDescriptionTough()
        case 3...4: return L10n.moodDescriptionStruggling()
        case 5...6: return L10n.moodDescriptionOkay()
        case 7...8: return L10n.moodDescriptionGood()
        case 9...10: return L10n.moodDescriptionGreat()
        default: return ""
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: AppLanguage.current == .sv ? "sv_SE" : "en_US")
        formatter.dateStyle = .full
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

#Preview {
    DailyJournalView()
}

