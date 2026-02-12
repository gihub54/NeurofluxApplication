import SwiftUI

struct AICoachView: View {
    @ObservedObject var viewModel: AICoachViewModel
    @ObservedObject var subscriptionManager = SubscriptionManager.shared
    @Environment(\.appTheme) private var theme
    @State private var scrollProxy: ScrollViewProxy?
    @State private var showingPaywall = false
    @State private var showScrollToTop = false
    @State private var scrollOffset: CGFloat = 0
    @State private var showingPersonalitySettings = false
    
    private var screenBackground: Color {
        theme.backgroundColor ?? Color(uiColor: .systemBackground)
    }
    
    var body: some View {
        NavigationView {
            ZStack(alignment: .top) {
                screenBackground
                    .ignoresSafeArea(.all)
                
                VStack(spacing: 0) {
                    // Usage banner
                    if subscriptionManager.remainingChatMessages() <= 5 {
                        usageBanner
                    }
                    ScrollViewReader { proxy in
                        ScrollView {
                            GeometryReader { geometry in
                                Color.clear.preference(
                                    key: ChatScrollOffsetPreferenceKey.self,
                                    value: geometry.frame(in: .named("chatScroll")).minY
                                )
                            }
                            .frame(height: 0)
                            
                            VStack(spacing: 16) {
                                ForEach(viewModel.messages) { message in
                                    MessageBubble(message: message)
                                        .id(message.id)
                                }
                                
                                if viewModel.isTyping {
                                    TypingIndicator()
                                }
                            }
                            .padding()
                        }
                        .coordinateSpace(name: "chatScroll")
                        .onPreferenceChange(ChatScrollOffsetPreferenceKey.self) { value in
                            scrollOffset = value
                            showScrollToTop = value < -150
                        }
                        .onAppear {
                            scrollProxy = proxy
                        }
                        .onChange(of: viewModel.messages.count) { _, _ in
                            if let lastMessage = viewModel.messages.last {
                                withAnimation {
                                    proxy.scrollTo(lastMessage.id, anchor: .bottom)
                                }
                            }
                        }
                        .onChange(of: viewModel.messages.last?.content ?? "") { _, _ in
                            if let lastMessage = viewModel.messages.last {
                                proxy.scrollTo(lastMessage.id, anchor: .bottom)
                            }
                        }
                    }
                    .background(Color.clear)
                
                    if !viewModel.quickReplies.isEmpty && !viewModel.hasUserMessages {
                        Rectangle()
                            .fill(theme.accentColor ?? Color.blue)
                            .frame(height: 1)
                            .opacity(0.5)
                        quickRepliesSection
                    }
                    
                    VStack(spacing: 0) {
                        inputSection
                    }
                    .padding(.bottom, 80)
                    .background(inputStripBackground)
                }
                .navigationTitle(L10n.aiCoach())
                .toolbar {
                    if subscriptionManager.currentTier == .premium {
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button(action: {
                                showingPersonalitySettings = true
                            }) {
                                Image(systemName: "slider.horizontal.3")
                                    .font(.system(size: 18))
                            }
                        }
                    }
                }
                .sheet(isPresented: $showingPaywall) {
                    PaywallView(reason: L10n.paywallAICoachReason())
                }
                .sheet(isPresented: $showingPersonalitySettings) {
                    AIPersonalitySettingsView(viewModel: viewModel)
                }
                
                if showScrollToTop {
                    let accent = theme.accentColor ?? .blue
                    Button(action: {
                        if let firstMessage = viewModel.messages.first {
                            withAnimation {
                                scrollProxy?.scrollTo(firstMessage.id, anchor: .top)
                            }
                        }
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.up")
                                .font(.caption)
                            Text(L10n.scrollToTop())
                                .font(.caption)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(accent.opacity(0.9))
                        .foregroundColor(.white)
                        .cornerRadius(16)
                        .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
        }
    }
    
    private var usageBanner: some View {
        HStack {
            Image(systemName: "info.circle.fill")
                .foregroundColor(.orange)
            
            Text(L10n.messagesRemainingToday(subscriptionManager.remainingChatMessages()))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            Spacer()
            
            if subscriptionManager.currentTier == .free {
                Button(L10n.upgrade()) {
                    showingPaywall = true
                }
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(theme.accentColor ?? .blue)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Color.orange.opacity(0.1))
    }
    
    private var quickRepliesSection: some View {
        let accent = theme.accentColor ?? .blue
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(viewModel.quickReplies) { reply in
                    Button(action: {
                        viewModel.selectQuickReply(reply)
                    }) {
                        HStack(spacing: 8) {
                            Image(systemName: reply.icon)
                                .font(.caption)
                            Text(reply.text)
                                .font(.subheadline)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(accent.opacity(0.1))
                        .foregroundColor(accent)
                        .cornerRadius(20)
                        .overlay(
                            RoundedRectangle(cornerRadius: 20)
                                .stroke(accent.opacity(0.3), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 12)
        .background(theme.sectionBackgroundColor ?? Color(uiColor: .secondarySystemBackground))
    }
    
    /// Input strip: distinct and not white; use section shade.
    private var inputStripBackground: Color {
        theme.sectionBackgroundColor ?? Color(uiColor: .secondarySystemBackground)
    }
    
    /// Inner box around "Type a message..." – distinct from strip, not white.
    private var inputInnerBoxBackground: Color {
        theme.backgroundColor ?? theme.sectionBackgroundColor ?? Color(uiColor: .tertiarySystemFill)
    }
    
    private var inputStripBorderColor: Color {
        theme.accentColor ?? .blue
    }
    
    private var inputSection: some View {
        HStack(spacing: 12) {
            ZStack(alignment: .leading) {
                if !viewModel.canSendMessage() {
                    Button(action: {
                        showingPaywall = true
                    }) {
                        HStack {
                            Text(L10n.messageLimitReached())
                                .foregroundColor(.secondary)
                            Spacer()
                            Image(systemName: "lock.fill")
                                .foregroundColor(.orange)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity)
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(20)
                    }
                    .buttonStyle(.plain)
                } else {
                    TextField(L10n.typeAMessage(), text: $viewModel.inputText, axis: .vertical)
                        .textFieldStyle(.plain)
                        .padding(12)
                        .background(inputInnerBoxBackground)
                        .cornerRadius(20)
                        .lineLimit(1...5)
                }
            }
            
            Button(action: {
                if viewModel.canSendMessage() {
                    viewModel.sendMessage()
                } else {
                    showingPaywall = true
                }
            }) {
                let accent = theme.accentColor ?? .blue
                Image(systemName: viewModel.canSendMessage() ? "arrow.up.circle.fill" : "lock.circle.fill")
                    .font(.system(size: 32))
                    .foregroundColor(
                        viewModel.canSendMessage()
                            ? (viewModel.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? .gray : accent)
                            : .orange
                    )
            }
        }
        .padding()
        .background(inputStripBackground)
        .overlay(alignment: .top) {
            Rectangle()
                .frame(height: 1)
                .foregroundStyle(inputStripBorderColor.opacity(0.5))
        }
    }
}

struct MessageBubble: View {
    let message: ChatMessage
    @Environment(\.appTheme) private var theme
    
    var body: some View {
        HStack {
            if message.role == .user {
                Spacer(minLength: 60)
            }
            
            VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 4) {
                Text(message.content)
                    .font(.body)
                    .padding(12)
                    .background(bubbleColor)
                    .foregroundColor(message.role == .user ? .white : .primary)
                    .cornerRadius(16)
                
                Text(formatTime(message.timestamp))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)
            }
            
            if message.role == .assistant {
                Spacer(minLength: 60)
            }
        }
    }
    
    private var bubbleColor: Color {
        if message.role == .user {
            return theme.accentColor ?? .blue
        }
        return theme.sectionBackgroundColor ?? theme.cardBackgroundColor ?? Color(uiColor: .secondarySystemBackground)
    }
    
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

struct TypingIndicator: View {
    @State private var animationAmount = 0.0
    
    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<3) { index in
                Circle()
                    .fill(Color.gray)
                    .frame(width: 8, height: 8)
                    .scaleEffect(animationAmount == Double(index) ? 1.2 : 0.8)
                    .animation(
                        Animation.easeInOut(duration: 0.6)
                            .repeatForever()
                            .delay(Double(index) * 0.2),
                        value: animationAmount
                    )
            }
        }
        .padding(12)
        .background(Color.gray.opacity(0.1))
        .cornerRadius(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading, 16)
        .onAppear {
            animationAmount = 0
            withAnimation {
                animationAmount = 1
            }
        }
    }
}

struct ChatScrollOffsetPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

struct AIPersonalitySettingsView: View {
    @ObservedObject var viewModel: AICoachViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appTheme) private var theme
    @AppStorage("ai_coach_clear_chat_on_app_close") private var clearChatOnAppClose = false
    @State private var showClearHistoryConfirmation = false
    @State private var showClearMemoryConfirmation = false
    
    private var screenBackground: Color {
        theme.backgroundColor ?? Color(uiColor: .systemGroupedBackground)
    }
    
    private var rowBackground: Color {
        theme.sectionBackgroundColor ?? theme.cardBackgroundColor ?? Color(uiColor: .secondarySystemGroupedBackground)
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                screenBackground
                    .ignoresSafeArea()
                Form {
                Section {
                    Text(L10n.personalitySettingsDescription())
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .listRowBackground(rowBackground)
                } header: {
                    Text(L10n.personalitySettings())
                }
                
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(L10n.communicationStyle())
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            Spacer()
                            Text(viewModel.personality.directnessDescription)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        
                        Slider(
                            value: Binding(
                                get: { 11 - viewModel.personality.directness },
                                set: { viewModel.personality.directness = 11 - $0 }
                            ),
                            in: 1...10,
                            step: 1
                        )
                            .tint(theme.accentColor ?? .blue)
                            .onChange(of: viewModel.personality.directness) { _, _ in
                                viewModel.savePersonality()
                            }
                        
                        HStack {
                            VStack(alignment: .leading) {
                                Text(L10n.direct())
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                Text(L10n.honest())
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing) {
                                Text(L10n.gentle())
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                Text(L10n.encouraging())
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .listRowBackground(rowBackground)
                } header: {
                    Text(L10n.directness())
                } footer: {
                    Text(L10n.directnessFooter())
                }
                
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(L10n.empathyLevel())
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            Spacer()
                            Text(viewModel.personality.empathyDescription)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        
                        Slider(value: $viewModel.personality.empathyLevel, in: 1...10, step: 1)
                            .accentColor(.pink)
                            .onChange(of: viewModel.personality.empathyLevel) { _, _ in
                                viewModel.savePersonality()
                            }
                        
                        HStack {
                            Text(L10n.practical())
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(L10n.empathetic())
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .listRowBackground(rowBackground)
                } header: {
                    Text(L10n.emotionalResponse())
                } footer: {
                    Text(L10n.emotionalResponseFooter())
                }
                
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(L10n.responseLength())
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            Spacer()
                            Text(viewModel.personality.detailDescription)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        
                        Slider(value: $viewModel.personality.detailLevel, in: 1...10, step: 1)
                            .accentColor(.purple)
                            .onChange(of: viewModel.personality.detailLevel) { _, _ in
                                viewModel.savePersonality()
                            }
                        
                        HStack {
                            Text(L10n.brief())
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(L10n.detailed())
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .listRowBackground(rowBackground)
                } header: {
                    Text(L10n.detailLevel())
                } footer: {
                    Text(L10n.detailLevelFooter())
                }
                
                Section {
                    Toggle(L10n.clearChatWhenAppCloses(), isOn: $clearChatOnAppClose)
                        .listRowBackground(rowBackground)
                } footer: {
                    Text(L10n.clearChatWhenAppClosesFooter())
                }
                
                Section {
                    Button(action: { showClearHistoryConfirmation = true }) {
                        HStack {
                            Image(systemName: "trash")
                                .foregroundColor(.red)
                            Text(L10n.clearConversationHistory())
                                .foregroundColor(.red)
                        }
                    }
                    .listRowBackground(rowBackground)
                } footer: {
                    Text(L10n.clearHistoryFooter())
                }
                
                Section {
                    Button(action: { showClearMemoryConfirmation = true }) {
                        HStack {
                            Image(systemName: "brain.head.profile")
                                .foregroundColor(.orange)
                            Text(L10n.clearAIMemory())
                                .foregroundColor(.orange)
                        }
                    }
                    .listRowBackground(rowBackground)
                } footer: {
                    Text(L10n.clearMemoryFooter())
                }
            }
            .scrollContentBackground(theme.backgroundColor != nil ? .hidden : .automatic)
            .tint(theme.accentColor ?? .blue)
            .navigationTitle(L10n.aiPersonality())
            .navigationBarTitleDisplayMode(.inline)
            .alert(L10n.clearHistoryConfirmationTitle(), isPresented: $showClearHistoryConfirmation) {
                Button(L10n.cancel(), role: .cancel) {}
                Button(L10n.clearConversationHistory(), role: .destructive) {
                    viewModel.clearConversationHistory()
                }
            } message: {
                Text(L10n.clearHistoryConfirmationMessage())
            }
            .alert(L10n.clearMemoryConfirmationTitle(), isPresented: $showClearMemoryConfirmation) {
                Button(L10n.cancel(), role: .cancel) {}
                Button(L10n.clearAIMemory(), role: .destructive) {
                    viewModel.clearAllMemory()
                }
            } message: {
                Text(L10n.clearMemoryConfirmationMessage())
            }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.done()) {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    AICoachView(viewModel: AICoachViewModel(
        mentalHealthVM: MentalHealthViewModel(),
        journalViewModel: DailyJournalViewModel(),
        calendarViewModel: CalendarViewModel()
    ))
}

