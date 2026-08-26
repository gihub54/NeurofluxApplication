import SwiftUI

struct AICoachView: View {
    @ObservedObject var viewModel: AICoachViewModel
    var onOpenMoreMenu: (() -> Void)?
    @ObservedObject var subscriptionManager = SubscriptionManager.shared
    @Environment(\.appTheme) private var theme
    @State private var scrollProxy: ScrollViewProxy?
    @State private var showingPaywall = false
    @State private var showScrollToTop = false
    @State private var scrollOffset: CGFloat = 0
    @State private var showingPersonalitySettings = false
    @State private var showingAIConsent = false
    @State private var pendingQuickReplyText: String?
    @State private var scrolledMessageID: UUID?
    
    private var screenBackground: Color {
        theme.backgroundColor ?? Color(uiColor: .systemBackground)
    }
    
    var body: some View {
        VStack(spacing: 0) {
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

                    LazyVStack(spacing: 16) {
                        ForEach(viewModel.messages) { message in
                            MessageBubble(message: message)
                                .id(message.id)
                        }

                        if viewModel.isTyping {
                            TypingIndicator()
                                .id("typing-indicator")
                        }
                    }
                    .padding()
                    .scrollTargetLayout()
                }
                .coordinateSpace(name: "chatScroll")
                .scrollPosition(id: $scrolledMessageID, anchor: .bottom)
                .scrollDismissesKeyboard(.interactively)
                .scrollContentBackground(.hidden)
                .onPreferenceChange(ChatScrollOffsetPreferenceKey.self) { value in
                    scrollOffset = value
                    showScrollToTop = value < -150
                }
                .onAppear {
                    scrollProxy = proxy
                    restoreOrScrollToBottom(using: proxy)
                }
                .onDisappear {
                    if let scrolledMessageID {
                        viewModel.savedScrollMessageId = scrolledMessageID
                    }
                }
                .onChange(of: scrolledMessageID) { _, newValue in
                    if let newValue {
                        viewModel.savedScrollMessageId = newValue
                    }
                }
                .onChange(of: viewModel.messages.count) { _, _ in
                    if let lastMessage = viewModel.messages.last {
                        withAnimation {
                            scrolledMessageID = lastMessage.id
                            proxy.scrollTo(lastMessage.id, anchor: .bottom)
                        }
                    }
                }
                .onChange(of: viewModel.messages.last?.content ?? "") { _, _ in
                    if let lastMessage = viewModel.messages.last {
                        scrolledMessageID = lastMessage.id
                        proxy.scrollTo(lastMessage.id, anchor: .bottom)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if !viewModel.quickReplies.isEmpty && !viewModel.hasUserMessages {
                Rectangle()
                    .fill(Color.gray.opacity(0.3))
                    .frame(height: 0.5)
                quickRepliesSection
            }

            inputSection
                .background(inputStripBackground)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(screenBackground)
        .overlay(alignment: .top) {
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
        .navigationTitle(L10n.aiCoach())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                if subscriptionManager.currentTier == .premium {
                    Button(action: {
                        showingPersonalitySettings = true
                    }) {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 20))
                            .foregroundStyle(.primary)
                    }
                }
                if let onOpenMoreMenu {
                    MoreMenuButton(action: onOpenMoreMenu)
                }
            }
        }
        .sheet(isPresented: $showingPaywall) {
            PaywallView(reason: L10n.paywallAICoachReason())
        }
        .sheet(isPresented: $showingPersonalitySettings) {
            AIPersonalitySettingsView(viewModel: viewModel)
        }
        .overlay {
            if showingAIConsent {
                AIConsentSheet(isPresented: $showingAIConsent, onAccept: {
                    if let text = pendingQuickReplyText {
                        viewModel.sendMessage(text)
                        pendingQuickReplyText = nil
                    } else {
                        viewModel.sendMessage()
                    }
                })
            }
        }
    }

    private func restoreOrScrollToBottom(using proxy: ScrollViewProxy) {
        DispatchQueue.main.async {
            if viewModel.scrollToBottomOnAppear {
                if let lastMessage = viewModel.messages.last {
                    scrolledMessageID = lastMessage.id
                    proxy.scrollTo(lastMessage.id, anchor: .bottom)
                }
                viewModel.scrollToBottomOnAppear = false
            } else if let savedId = viewModel.savedScrollMessageId,
                      viewModel.messages.contains(where: { $0.id == savedId }) {
                scrolledMessageID = savedId
                proxy.scrollTo(savedId, anchor: .center)
            } else if let lastMessage = viewModel.messages.last {
                scrolledMessageID = lastMessage.id
                proxy.scrollTo(lastMessage.id, anchor: .bottom)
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
                        if !AIConsentManager.hasConsented {
                            pendingQuickReplyText = reply.text
                            KeyboardDismisser.dismiss()
                            showingAIConsent = true
                            return
                        }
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
                if !AIConsentManager.hasConsented {
                    KeyboardDismisser.dismiss()
                    showingAIConsent = true
                    return
                }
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
                .frame(height: 0.5)
                .foregroundStyle(Color.gray.opacity(0.3))
        }
    }
}

struct MessageBubble: View {
    let message: ChatMessage
    @Environment(\.appTheme) private var theme
    
    private var isSwedish: Bool {
        (UserDefaults.standard.string(forKey: "app_language") ?? "sv") == "sv"
    }
    
    var body: some View {
        HStack {
            if message.role == .user {
                Spacer(minLength: 60)
            }
            
            VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 4) {
                messageContent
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
    
    @ViewBuilder
    private var messageContent: some View {
        if message.role == .user {
            Text(message.content)
        } else {
            StructuredAssistantMessageView(content: message.content, isSwedish: isSwedish)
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

struct StructuredAssistantMessageView: View {
    let content: String
    let isSwedish: Bool

    private var parsed: AssistantMessageFormatter.ParsedMessage {
        AssistantMessageFormatter.parse(content)
    }

    var body: some View {
        let message = parsed
        // Fallback: plain markdown when there aren't multiple tips to structure.
        if message.tips.count < 2 {
            SourceAwareMessageView(content: content, isSwedish: isSwedish)
        } else {
            VStack(alignment: .leading, spacing: 12) {
                if let intro = message.intro {
                    Text(intro)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if message.intro != nil {
                    Divider()
                }

                VStack(alignment: .leading, spacing: 14) {
                    ForEach(message.tips) { tip in
                        tipRow(tip)
                    }
                }

                if message.outro != nil {
                    Divider()
                }

                if let outro = message.outro {
                    Text(outro)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    @ViewBuilder
    private func tipRow(_ tip: AssistantMessageFormatter.ParsedTip) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text("•")
                .fontWeight(.semibold)
            VStack(alignment: .leading, spacing: 4) {
                (
                    Text(tip.title + (tip.title.hasSuffix(":") ? "" : ":") + " ")
                        .fontWeight(.semibold)
                    + Text(tip.body)
                )
                .fixedSize(horizontal: false, vertical: true)

                if let source = tip.source {
                    Link(
                        isSwedish
                            ? "Källa: \(source.title(isSwedish: true))"
                            : "Source: \(source.title(isSwedish: false))",
                        destination: source.url
                    )
                    .font(.footnote)
                }
            }
        }
    }
}

/// Parses AI coach text into intro / tips / outro without relying on Markdown line breaks.
enum AssistantMessageFormatter {
    struct ParsedTip: Identifiable {
        let id = UUID()
        let title: String
        let body: String
        let source: HealthSource?
    }

    struct ParsedMessage {
        var intro: String?
        var tips: [ParsedTip]
        var outro: String?
    }

    static func normalize(_ raw: String) -> String {
        var text = raw
        text = text.replacingOccurrences(
            of: #"\.([A-ZÅÄÖ])"#,
            with: ". $1",
            options: .regularExpression
        )
        // **Title: ** → **Title:**
        text = text.replacingOccurrences(
            of: #"\*\*([^*\n]{2,120}?):\s*\*\*"#,
            with: "**$1:**",
            options: .regularExpression
        )
        text = text.replacingOccurrences(
            of: #"(\S)(\[SOURCE:)"#,
            with: "$1 $2",
            options: .regularExpression
        )
        text = text.replacingOccurrences(
            of: #"(\[SOURCE:[a-z0-9_]+\])(\S)"#,
            with: "$1 $2",
            options: .regularExpression
        )
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func parse(_ raw: String) -> ParsedMessage {
        let text = normalize(raw)
        let pattern = #"\*\*([^*\n]{2,120}):\*\*"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return ParsedMessage(intro: text, tips: [], outro: nil)
        }

        let ns = text as NSString
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: ns.length))

        // Also accept **Title** – style tips if colon style wasn't found enough times.
        let dashPattern = #"\*\*([^*\n]{2,120})\*\*\s*[–—-]\s*"#
        let dashRegex = try? NSRegularExpression(pattern: dashPattern)
        let effectiveMatches: [NSTextCheckingResult]
        let titleGroup: Int
        if matches.count >= 2 {
            effectiveMatches = matches
            titleGroup = 1
        } else if let dashRegex {
            let dashMatches = dashRegex.matches(in: text, range: NSRange(location: 0, length: ns.length))
            guard dashMatches.count >= 2 else {
                return ParsedMessage(intro: text, tips: [], outro: nil)
            }
            effectiveMatches = dashMatches
            titleGroup = 1
        } else {
            return ParsedMessage(intro: text, tips: [], outro: nil)
        }

        let starts = effectiveMatches.compactMap { Range($0.range, in: text)?.lowerBound }
        guard let firstTip = starts.first else {
            return ParsedMessage(intro: text, tips: [], outro: nil)
        }

        let intro = String(text[text.startIndex..<firstTip])
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanedIntro = Self.cleanListArtifacts(intro)

        var tips: [ParsedTip] = []
        var outro: String?

        for (index, match) in effectiveMatches.enumerated() {
            guard let fullRange = Range(match.range, in: text),
                  let titleRange = Range(match.range(at: titleGroup), in: text) else { continue }

            let segmentEnd = index + 1 < starts.count ? starts[index + 1] : text.endIndex
            let title = String(text[titleRange]).trimmingCharacters(in: .whitespacesAndNewlines)
            var body = String(text[fullRange.upperBound..<segmentEnd])
                .trimmingCharacters(in: .whitespacesAndNewlines)

            var source: HealthSource?
            let citations = HealthTipBank.resolveCitations(in: body, isSwedish: true)
            if let first = citations.first {
                source = first.source
                body = body.replacingOccurrences(
                    of: #"\s*\[SOURCE:[a-z0-9_]+\]\s*"#,
                    with: " ",
                    options: .regularExpression
                )
            }

            body = Self.cleanListArtifacts(body)

            if index == effectiveMatches.count - 1 {
                if let sep = body.range(of: "\n\n") {
                    outro = String(body[sep.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
                    body = String(body[..<sep.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
                } else if let glued = splitTrailingOutro(from: body) {
                    body = glued.tipBody
                    outro = glued.outro
                }
                body = Self.cleanListArtifacts(body)
                outro = outro.map { Self.cleanListArtifacts($0) }
            }

            tips.append(ParsedTip(title: title, body: body, source: source))
        }

        return ParsedMessage(
            intro: cleanedIntro.isEmpty ? nil : cleanedIntro,
            tips: tips,
            outro: (outro?.isEmpty == false) ? outro : nil
        )
    }

    /// Strips leftover markdown list markers (`-`, `*`) the model inserts around tips.
    private static func cleanListArtifacts(_ text: String) -> String {
        var result = text
        result = result.replacingOccurrences(
            of: #"^\s*[-*•]\s+"#,
            with: "",
            options: .regularExpression
        )
        result = result.replacingOccurrences(
            of: #"\s*[-*•]\s*$"#,
            with: "",
            options: .regularExpression
        )
        result = result.replacingOccurrences(
            of: #"\n\s*[-*•]\s*\n"#,
            with: "\n",
            options: .regularExpression
        )
        result = result.replacingOccurrences(
            of: #"\n\s*[-*•]\s*$"#,
            with: "",
            options: .regularExpression
        )
        result = result.replacingOccurrences(
            of: #"\s+[-*•]\s+(?=\[SOURCE:)"#,
            with: " ",
            options: .regularExpression
        )
        // "clarity. -" or "manageable -" left before a source/next tip
        result = result.replacingOccurrences(
            of: #"\s+[-*•](\s|$)"#,
            with: "$1",
            options: .regularExpression
        )
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func splitTrailingOutro(from body: String) -> (tipBody: String, outro: String)? {
        let starters = [
            "Building ", "Additionally", "Also,", "If you", "Remember",
            "It's also", "It is also", "It's great", "Premium "
        ]
        for starter in starters {
            if let range = body.range(of: starter), range.lowerBound > body.startIndex {
                let tipBody = String(body[..<range.lowerBound])
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                let outro = String(body[range.lowerBound...])
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if tipBody.count > 10, outro.count > 20 {
                    return (tipBody, outro)
                }
            }
        }
        return nil
    }

    // Kept for post-stream cleanup in the view model.
    static func displayBlocks(from raw: String) -> [String] {
        let message = parse(raw)
        var parts: [String] = []
        if let intro = message.intro { parts.append(intro) }
        if !message.tips.isEmpty {
            let list = message.tips.map { tip in
                var line = "- **\(tip.title):** \(tip.body)"
                if let source = tip.source {
                    line += " [SOURCE:\(source.id)]"
                }
                return line
            }.joined(separator: "\n")
            parts.append(list)
        }
        if let outro = message.outro { parts.append(outro) }
        return parts.isEmpty ? [normalize(raw)] : parts
    }
}

struct SourceAwareMessageView: View {
    let content: String
    let isSwedish: Bool
    
    var body: some View {
        Text(attributedContent)
    }
    
    private var attributedContent: AttributedString {
        let prepared = AssistantMessageFormatter.normalize(content)
        let markdown = contentWithResolvedCitations(in: prepared)
        var options = AttributedString.MarkdownParsingOptions()
        options.interpretedSyntax = .full
        if let parsed = try? AttributedString(markdown: markdown, options: options) {
            return parsed
        }
        options.interpretedSyntax = .inlineOnlyPreservingWhitespace
        return (try? AttributedString(markdown: markdown, options: options))
            ?? AttributedString(prepared)
    }

    private func contentWithResolvedCitations(in prepared: String) -> String {
        let citations = HealthTipBank.resolveCitations(in: prepared, isSwedish: isSwedish)
        guard !citations.isEmpty else { return prepared }

        var result = ""
        var lastEnd = prepared.startIndex

        for (range, source) in citations {
            result += prepared[lastEnd..<range.lowerBound]
            if let last = result.last, !last.isWhitespace, last != "\n" {
                result += " "
            }
            let label = isSwedish
                ? "Källa: \(source.title(isSwedish: true))"
                : "Source: \(source.title(isSwedish: false))"
            result += "[\(label)](\(source.url.absoluteString))"
            lastEnd = range.upperBound
            while lastEnd < prepared.endIndex,
                  prepared[lastEnd] == " " || prepared[lastEnd] == "\t" {
                lastEnd = prepared.index(after: lastEnd)
            }
            if lastEnd < prepared.endIndex, prepared[lastEnd] != "\n" {
                result += " "
            }
        }
        result += prepared[lastEnd..<prepared.endIndex]
        return result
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

