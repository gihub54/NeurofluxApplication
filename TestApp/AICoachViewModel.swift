import Foundation
import SwiftUI

struct ChatMessage: Identifiable, Codable {
    let id: UUID
    let role: MessageRole
    var content: String
    let timestamp: Date
    
    enum MessageRole: String, Codable {
        case user
        case assistant
    }
    
    init(role: MessageRole, content: String, timestamp: Date = Date()) {
        self.id = UUID()
        self.role = role
        self.content = content
        self.timestamp = timestamp
    }
}

struct QuickReply: Identifiable {
    let id = UUID()
    let text: String
    let icon: String
}

@MainActor
final class AICoachViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var inputText: String = ""
    @Published var isTyping: Bool = false
    @Published var quickReplies: [QuickReply] = []
    @Published var userMemory: AICoachMemory = AICoachMemory()
    @Published var personality: AICoachPersonality = AICoachPersonality()

    /// After a cold launch, scroll chat to the latest message once.
    var scrollToBottomOnAppear = true
    /// Message to restore when returning to this tab without killing the app.
    var savedScrollMessageId: UUID?
    
    var hasUserMessages: Bool {
        messages.contains { $0.role == .user }
    }
    
    private let client: LLMClient
    private let mentalHealthVM: MentalHealthViewModel
    private let journalViewModel: DailyJournalViewModel
    private let calendarViewModel: CalendarViewModel
    
    private let memoryStorageKey = "ai_coach_memory"
    private let messagesStorageKey = "ai_coach_messages"
    private let personalityStorageKey = "ai_coach_personality"
    private let premiumSuggestionsStorageKey = "ai_coach_premium_suggestions"
    
    private var premiumSuggestionPool: [String] = []
    private var isRefreshingPremiumSuggestions = false
    
    init(mentalHealthVM: MentalHealthViewModel, journalViewModel: DailyJournalViewModel, calendarViewModel: CalendarViewModel) {
        // Backend URL - Railway production
        let backendURL = URL(string: "https://neuroflux-production-00ba.up.railway.app/api/chat")!
        self.client = LLMClient(
            apiKey: "",
            model: "gpt-4o-mini",
            endpoint: backendURL,
            useAuth: false
        )
        self.mentalHealthVM = mentalHealthVM
        self.journalViewModel = journalViewModel
        self.calendarViewModel = calendarViewModel
        
        loadMemory()
        loadPersonality()
        loadMessages()
        loadPremiumSuggestions()
        observeContextChanges()
        
        if messages.isEmpty {
            setupInitialConversation()
        } else if !hasUserMessages {
            updateQuickRepliesForCurrentState()
        }
        
        if hasPremiumFeatures(), premiumSuggestionPool.isEmpty {
            Task {
                await refreshPremiumSuggestionsFromBackend()
            }
        }
    }
    
    private func setupInitialConversation() {
        let welcomeMessage = ChatMessage(
            role: .assistant,
            content: L10n.aiCoachWelcomeMessage()
        )
        messages.append(welcomeMessage)
        
        updateQuickRepliesForCurrentState()
    }
    
    private static let allQuickReplyCandidates: [(key: String, icon: String)] = [
        ("reduce_stress", "brain.head.profile"),
        ("analyze_blocks", "chart.bar.fill"),
        ("build_routine", "clock.fill"),
        ("coping", "heart.fill"),
        ("sleep_better", "moon.zzz.fill"),
        ("anxiety", "brain.head.profile"),
        ("motivated", "flame.fill"),
        ("mindfulness", "leaf.fill"),
        ("boundaries", "person.2.fill"),
        ("plan_week", "calendar"),
        ("overwhelmed", "cloud.rain.fill"),
        ("focus", "target"),
        ("breathing", "wind"),
        ("habits", "checkmark.circle.fill"),
    ]
    
    private static let quickRepliesToShow = 6
    
    private func setupQuickReplies() {
        updateQuickRepliesForCurrentState()
    }
    
    func shuffleQuickReplies() {
        quickReplies = Self.allQuickReplyCandidates
            .shuffled()
            .prefix(Self.quickRepliesToShow)
            .map { QuickReply(text: L10n.quickReply($0.key), icon: $0.icon) }
    }
    
    func sendMessage(_ text: String? = nil) {
        let messageText = text ?? inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !messageText.isEmpty else { return }
        
        // Check if user can send message
        guard SubscriptionManager.shared.canSendChatMessage() else {
            return // Let the view handle showing paywall
        }
        
        inputText = ""
        
        let userMessage = ChatMessage(role: .user, content: messageText)
        messages.append(userMessage)
        saveMessages()
        
        // Record the message
        SubscriptionManager.shared.recordChatMessage()
        
        Task {
            await streamResponse(userMessage: messageText)
        }
    }
    
    func canSendMessage() -> Bool {
        return SubscriptionManager.shared.canSendChatMessage()
    }
    
    private func streamResponse(userMessage: String) async {
        isTyping = true
        
        let context = buildContext()
        let isPremium = SubscriptionManager.shared.currentTier == .premium
        
        let systemPrompt: String
        let tipsSection = buildTipsSectionForPrompt()
        
        if isPremium {
            let directnessGuidance = getDirectnessGuidance()
            let empathyGuidance = getEmpathyGuidance()
            let detailGuidance = getDetailGuidance()
            
            systemPrompt = """
            You are an advanced AI mental health companion with full access to the user's mental health data.
            
            \(context)
            
            CAPABILITIES (Premium):
            - You have access to their life aspect scores, journal entries, and calendar
            - You can see mood trends and patterns over time
            - Your responses automatically extract and save important information to their profile
            - You have persistent memory that survives conversation resets
            - You can reference their hobbies, goals, stressors from any past conversation
            - Provide personalized, context-aware advice based on ALL available data
            - You have full conversation history and remember everything discussed
            
            PERSONALITY SETTINGS (User's preferences):
            - Communication style: \(directnessGuidance)
            - Empathy level: \(empathyGuidance)
            - Response detail: \(detailGuidance)
            
            \(tipsSection)
            
            FORMATTING (use sparingly — this is a mobile chat):
            - Prefer short paragraphs
            - CRITICAL: When giving 2+ tips, you MUST use a markdown bullet list with a real newline before each dash, like:
              - **Tip name:** explanation. [SOURCE:id]
            - Bold tips must look exactly like **Tip name:** (colon inside the bold, no space before closing **)
            - Never put multiple tips on the same line. Never write "Intro:Tip one Tip two".
            - Put [SOURCE:…] on the same bullet line as that tip, with spaces around it
            - Use numbered lists (1. 2. 3.) only for sequential steps
            - Use **bold** for tip names only
            - Do not use headings (#), tables, horizontal rules, or code blocks
            
            GUIDELINES:
            - Reference specific data points naturally (e.g., "I notice your Social Interaction score is 4/10")
            - Connect calendar events to potential stress patterns
            - Suggest activities aligned with their hobbies and interests
            - Track progress by referencing past journal entries
            - Remember and reference previous conversations naturally
            - When user shares important info (hobbies, goals, stressors), acknowledge it
            - Ask clarifying questions to build better understanding
            
            Your goal: Be a knowledgeable companion who truly understands their mental health journey.
            
            \(languageInstruction)
            """
        } else {
            systemPrompt = """
            You are an AI mental health companion. Be empathetic, supportive, and practical.
            
            User's current life aspects:
        \(context)
        
        \(tipsSection)
            
            Provide helpful, actionable advice. Keep responses concise (2-3 paragraphs max).
            Focus on practical steps and emotional support.
            
            FORMATTING (use sparingly — this is a mobile chat):
            - Prefer short paragraphs
            - CRITICAL: When giving 2+ tips, you MUST use a markdown bullet list with a real newline before each dash:
              - **Tip name:** explanation. [SOURCE:id]
            - Never put multiple tips on the same line
            - Put [SOURCE:…] on the same bullet line, with spaces around it
            - Use numbered lists for sequential steps
            - Do not use headings (#), tables, horizontal rules, or code blocks
            
            Note: This is the free tier. Gently mention that Premium unlocks deeper integration 
            with their journal, calendar, and personalized memory if relevant to the conversation.
            
            \(languageInstruction)
        """
        }
        
        // Include conversation history ONLY for Premium users
        let conversationHistory: [LLMMessage]
        if isPremium {
            conversationHistory = messages.dropLast().map { msg in
                LLMMessage(
                    role: msg.role == .user ? "user" : "assistant",
                    content: msg.content
                )
            }
        } else {
            // Free users: no memory between messages
            conversationHistory = []
        }
        
        let allMessages = [
            LLMMessage(role: "system", content: systemPrompt)
        ] + conversationHistory + [
            LLMMessage(role: "user", content: userMessage)
        ]
        
        do {
            let stream = try client.streamChat(messages: allMessages)
            
            var isFirstDelta = true
            
            for try await delta in stream {
                if isFirstDelta {
                    isTyping = false
                    let assistantMessage = ChatMessage(role: .assistant, content: delta)
                    messages.append(assistantMessage)
                    isFirstDelta = false
                } else {
                    if let lastIndex = messages.indices.last {
                        messages[lastIndex].content += delta
                    }
                }
            }

            if let lastIndex = messages.indices.last,
               messages[lastIndex].role == .assistant {
                messages[lastIndex].content = AssistantMessageFormatter.normalize(
                    messages[lastIndex].content
                )
            }
            
            saveMessages()
            
            // Extract important information for Premium users
            if isPremium {
                Task {
                    await extractMemoryFromConversation()
                }
            }
        } catch {
            let errorMessage = ChatMessage(role: .assistant, content: "I apologize, but I'm having trouble connecting right now. Please try again.")
            messages.append(errorMessage)
            saveMessages()
        }
        
        isTyping = false
    }
    
    private var languageInstruction: String {
        let lang = UserDefaults.standard.string(forKey: "app_language") ?? "sv"
        if lang == "sv" {
            return "IMPORTANT: You must respond in Swedish. Write all your messages in Swedish."
        }
        return "Respond in English."
    }
    
    private func buildTipsSectionForPrompt() -> String {
        let isSwedish = (UserDefaults.standard.string(forKey: "app_language") ?? "sv") == "sv"
        return """
            APPROVED HEALTH RECOMMENDATIONS (CRITICAL):
            When giving health, wellness, or self-care recommendations, you MUST use ONLY the tips below.
            - Base your advice strictly on these approved tips – stay close to the source text.
            - You may paraphrase slightly to fit the conversation, but do not invent new recommendations.
            - After each concrete recommendation, append the exact citation on the same line: [SOURCE:sourceId]
            - For empathy, clarifying questions, or general support, citations are not required.
            
            Approved tips (use the [SOURCE:...] ID as shown):
            \(HealthTipBank.allTipsForPrompt(isSwedish: isSwedish))
            
            Example:
            Here are a few things you can try:

            - Prova att gå en kort promenad – det kan förbättra humöret. [SOURCE:who_physical]
            - Ta korta pauser under dagen. [SOURCE:cdc_mental]
            """
    }
    
    private func buildContext() -> String {
        let isPremium = SubscriptionManager.shared.currentTier == .premium
        
        var context = ""
        
        // Life Aspects with detailed scores
        if !mentalHealthVM.lifeAspects.isEmpty {
            context += "=== LIFE ASPECTS ===\n"
            for aspect in mentalHealthVM.lifeAspects {
                context += "\(aspect.title) (\(aspect.category.rawValue)): Score \(Int(aspect.score))/10\n"
                if isPremium && !aspect.activeSuggestions.isEmpty {
                    context += "  Current suggestions: \(aspect.activeSuggestions.count) active\n"
                }
            }
            
            // Include the original prompt for Premium users
            if isPremium, let originalPrompt = mentalHealthVM.lastAnalysisPrompt {
                context += "\nOriginal prompt that created these aspects:\n\"\(originalPrompt)\"\n"
            }
            context += "\n"
        }
        
        // Premium: Journal entries (recent mood trends)
        if isPremium && !journalViewModel.entries.isEmpty {
            context += "=== RECENT JOURNAL ENTRIES ===\n"
            let recentEntries = Array(journalViewModel.entries.prefix(7))
            context += "7-day average mood: \(String(format: "%.1f", journalViewModel.getAverageMood(for: 7)))/10\n"
            context += "Trend: \(journalViewModel.getMoodTrend().description)\n"
            
            for entry in recentEntries.prefix(3) {
                let formatter = DateFormatter()
                formatter.dateStyle = .short
                context += "\(formatter.string(from: entry.date)): Mood \(Int(entry.moodScore))/10"
                if !entry.comment.isEmpty {
                    context += " - \"\(entry.comment.prefix(50))...\""
                }
                context += "\n"
            }
            context += "\n"
        }
        
        // Premium: Upcoming calendar events (stress indicators)
        if isPremium {
            let upcomingEvents = calendarViewModel.upcomingEvents(limit: 5)
            if !upcomingEvents.isEmpty {
                context += "=== UPCOMING EVENTS ===\n"
                let formatter = DateFormatter()
                formatter.dateStyle = .short
                formatter.timeStyle = .short
                
                for event in upcomingEvents {
                    context += "\(formatter.string(from: event.startDate)): \(event.title) [\(event.category.rawValue)]\n"
                }
                context += "\n"
            }
        }
        
        // Premium: User memory (hobbies, goals, stressors)
        if isPremium && hasMemoryData() {
            context += "=== USER PROFILE ===\n"
            
            if let lastPrompt = mentalHealthVM.lastAnalysisPrompt {
                context += "Last mental health analysis prompt: \"\(lastPrompt)\"\n"
            }
            
            if !userMemory.hobbies.isEmpty {
                context += "Hobbies/Interests: \(userMemory.hobbies.joined(separator: ", "))\n"
            }
            
            if !userMemory.goals.isEmpty {
                context += "Goals: \(userMemory.goals.joined(separator: ", "))\n"
            }
            
            if !userMemory.stressors.isEmpty {
                context += "Known stressors: \(userMemory.stressors.joined(separator: ", "))\n"
            }
            
            if !userMemory.copingStrategies.isEmpty {
                context += "Effective coping strategies: \(userMemory.copingStrategies.joined(separator: ", "))\n"
            }
            
            if !userMemory.importantFacts.isEmpty {
                context += "Important notes: \(userMemory.importantFacts.joined(separator: "; "))\n"
            }
            
            context += "\n"
        }
        
        if context.isEmpty {
            return "No data available yet. Encourage user to track their mental health."
        }
        
        return context
    }
    
    private func hasMemoryData() -> Bool {
        return !userMemory.hobbies.isEmpty ||
               !userMemory.goals.isEmpty ||
               !userMemory.stressors.isEmpty ||
               !userMemory.copingStrategies.isEmpty ||
               !userMemory.importantFacts.isEmpty ||
               mentalHealthVM.lastAnalysisPrompt != nil
    }
    
    func selectQuickReply(_ reply: QuickReply) {
        sendMessage(reply.text)
    }
    
    // MARK: - Personality Guidance
    
    private func getDirectnessGuidance() -> String {
        switch personality.directness {
        case 1...3:
            return "Be very gentle and encouraging. Use positive framing and soften difficult topics."
        case 4...6:
            return "Be balanced - supportive but honest. Don't avoid hard truths, but present them kindly."
        case 7...10:
            return "Be direct and honest. Users appreciate straightforward feedback without sugar-coating."
        default:
            return "Be balanced and supportive."
        }
    }
    
    private func getEmpathyGuidance() -> String {
        switch personality.empathyLevel {
        case 1...3:
            return "Focus on practical solutions. Be understanding but keep responses action-oriented."
        case 4...6:
            return "Balance empathy with practical advice. Validate feelings while suggesting next steps."
        case 7...10:
            return "Lead with deep empathy. Validate emotions thoroughly before suggesting solutions."
        default:
            return "Be understanding and caring."
        }
    }
    
    private func getDetailGuidance() -> String {
        switch personality.detailLevel {
        case 1...3:
            return "Keep responses brief (1-2 short paragraphs). Use a short bullet list only when listing concrete tips."
        case 4...6:
            return "Provide moderate detail (2-3 paragraphs). Use bullets or numbered steps when it improves clarity."
        case 7...10:
            return "Give thorough responses (3-5 paragraphs). Structure with short paragraphs; use lists for actionable steps."
        default:
            return "Provide moderate detail."
        }
    }
    
    // MARK: - Memory Management
    
    private func loadMemory() {
        guard let data = UserDefaults.standard.data(forKey: memoryStorageKey),
              let decoded = try? JSONDecoder().decode(AICoachMemory.self, from: data) else {
            return
        }
        
        userMemory = decoded
    }
    
    private func saveMemory() {
        if let encoded = try? JSONEncoder().encode(userMemory) {
            UserDefaults.standard.set(encoded, forKey: memoryStorageKey)
        }
    }
    
    private func loadPremiumSuggestions() {
        guard let data = UserDefaults.standard.data(forKey: premiumSuggestionsStorageKey),
              let decoded = try? JSONDecoder().decode([String].self, from: data) else {
            return
        }
        premiumSuggestionPool = decoded
    }
    
    private func savePremiumSuggestions() {
        if let data = try? JSONEncoder().encode(premiumSuggestionPool) {
            UserDefaults.standard.set(data, forKey: premiumSuggestionsStorageKey)
        }
    }
    
    private func observeContextChanges() {
        NotificationCenter.default.addObserver(
            forName: .aiCoachContextDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self = self else { return }
            guard self.hasPremiumFeatures() else { return }
            Task {
                await self.refreshPremiumSuggestionsFromBackend()
            }
        }
    }
    
    private func updateQuickRepliesForCurrentState() {
        // Only show quick replies when no user message has been sent yet
        guard !hasUserMessages else {
            quickReplies = []
            return
        }
        
        if hasPremiumFeatures(), !premiumSuggestionPool.isEmpty {
            let accentIcon = "sparkles"
            let suggestions = premiumSuggestionPool
                .shuffled()
                .prefix(Self.quickRepliesToShow)
                .map { QuickReply(text: $0, icon: accentIcon) }
            quickReplies = Array(suggestions)
        } else {
            shuffleQuickReplies()
        }
    }
    
    private func refreshPremiumSuggestionsFromBackend() async {
        guard hasPremiumFeatures() else { return }
        if isRefreshingPremiumSuggestions { return }
        isRefreshingPremiumSuggestions = true
        defer { isRefreshingPremiumSuggestions = false }
        
        let context = buildContext()
        let lang = UserDefaults.standard.string(forKey: "app_language") ?? "sv"
        let languageHint: String
        if lang == "sv" {
            languageHint = "Write all suggested questions in natural Swedish."
        } else {
            languageHint = "Write all suggested questions in natural English."
        }
        
        let systemPrompt = """
        You are an assistant that generates highly personalized suggested questions a user can ask an AI mental health coach.
        """
        
        let userPrompt = """
        The AI Coach helps the user with their mental health.
        
        USER CONTEXT:
        \(context)
        
        TASK:
        - Generate 15 short, concrete questions the user could ask the AI Coach next.
        - Make them feel personal and relevant to the user's situation and data.
        - Each question should be self-contained and understandable on its own.
        - Keep each question fairly short (max ~120 characters).
        
        FORMAT:
        Return ONLY a valid JSON array of strings, like:
        [
          "First question?",
          "Second question?",
          "Third question?"
        ]
        
        \(languageHint)
        """
        
        do {
            let messages = [
                LLMMessage(role: "system", content: systemPrompt),
                LLMMessage(role: "user", content: userPrompt)
            ]
            let stream = try client.streamChat(messages: messages)
            var response = ""
            for try await delta in stream {
                response += delta
            }
            
            let cleaned = response
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "```json", with: "")
                .replacingOccurrences(of: "```", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            
            guard let data = cleaned.data(using: .utf8) else { return }
            let decoded = try JSONSerialization.jsonObject(with: data, options: []) as? [String] ?? []
            let suggestions = decoded
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            
            guard !suggestions.isEmpty else { return }
            
            premiumSuggestionPool = Array(suggestions.prefix(15))
            savePremiumSuggestions()
            
            if !hasUserMessages {
                updateQuickRepliesForCurrentState()
            }
        } catch {
            print("Failed to refresh premium suggestions: \(error)")
        }
    }
    
    private func loadMessages() {
        guard let data = UserDefaults.standard.data(forKey: messagesStorageKey),
              let decoded = try? JSONDecoder().decode([ChatMessage].self, from: data) else {
            return
        }
        
        messages = decoded
    }
    
    private func saveMessages() {
        let recentMessages = Array(messages.suffix(50))
        
        if let encoded = try? JSONEncoder().encode(recentMessages) {
            UserDefaults.standard.set(encoded, forKey: messagesStorageKey)
        }
    }
    
    private func loadPersonality() {
        guard let data = UserDefaults.standard.data(forKey: personalityStorageKey),
              let decoded = try? JSONDecoder().decode(AICoachPersonality.self, from: data) else {
            return
        }
        
        personality = decoded
    }
    
    func savePersonality() {
        if let encoded = try? JSONEncoder().encode(personality) {
            UserDefaults.standard.set(encoded, forKey: personalityStorageKey)
        }
    }
    
    func clearConversationHistory() {
        messages.removeAll()
        saveMessages()
        setupInitialConversation()
    }
    
    // MARK: - Automatic Memory Extraction
    
    private func extractMemoryFromConversation() async {
        // Only extract if we have a recent conversation
        guard messages.count >= 3 else { return }
        
        // Get last few messages for context
        let recentMessages = Array(messages.suffix(6))
        let conversationText = recentMessages.map { msg in
            let role = msg.role == .user ? "User" : "AI"
            return "\(role): \(msg.content)"
        }.joined(separator: "\n\n")
        
        let extractionPrompt = """
        Analyze this conversation and extract ONLY clearly stated information about the user. 
        Return ONLY valid JSON with these exact fields (use empty arrays if nothing found):
        
        {
          "hobbies": ["hobby1", "hobby2"],
          "goals": ["goal1"],
          "stressors": ["stressor1"],
          "coping_strategies": ["strategy1"],
          "important_facts": ["fact1"]
        }
        
        Guidelines:
        - Only include things the USER explicitly stated (not suggested by AI)
        - Hobbies: Activities they enjoy or do regularly
        - Goals: Things they want to achieve or improve
        - Stressors: Things that cause stress or anxiety
        - Coping strategies: Methods they use or find helpful
        - Important facts: Other relevant personal information
        
        Conversation:
        \(conversationText)
        
        Return ONLY the JSON, nothing else.
        """
        
        do {
            let messages = [
                LLMMessage(role: "system", content: "You are a precise data extraction assistant. Return ONLY valid JSON."),
                LLMMessage(role: "user", content: extractionPrompt)
            ]
            
            let stream = try client.streamChat(messages: messages)
            var response = ""
            
            for try await delta in stream {
                response += delta
            }
            
            // Parse and save extracted information
            parseAndSaveExtractedMemory(response)
        } catch {
            // Silent fail - memory extraction is a nice-to-have
            print("Memory extraction failed: \(error)")
        }
    }
    
    private func parseAndSaveExtractedMemory(_ jsonString: String) {
        // Clean the response
        let cleaned = jsonString
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard let data = cleaned.data(using: .utf8) else { return }
        
        do {
            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] {
                var updated = false
                
                // Extract hobbies
                if let hobbies = json["hobbies"] as? [String] {
                    for hobby in hobbies where !hobby.isEmpty {
                        if !userMemory.hobbies.contains(hobby) {
                            userMemory.hobbies.append(hobby)
                            updated = true
                        }
                    }
                }
                
                // Extract goals
                if let goals = json["goals"] as? [String] {
                    for goal in goals where !goal.isEmpty {
                        if !userMemory.goals.contains(goal) {
                            userMemory.goals.append(goal)
                            updated = true
                        }
                    }
                }
                
                // Extract stressors
                if let stressors = json["stressors"] as? [String] {
                    for stressor in stressors where !stressor.isEmpty {
                        if !userMemory.stressors.contains(stressor) {
                            userMemory.stressors.append(stressor)
                            updated = true
                        }
                    }
                }
                
                // Extract coping strategies
                if let strategies = json["coping_strategies"] as? [String] {
                    for strategy in strategies where !strategy.isEmpty {
                        if !userMemory.copingStrategies.contains(strategy) {
                            userMemory.copingStrategies.append(strategy)
                            updated = true
                        }
                    }
                }
                
                // Extract important facts
                if let facts = json["important_facts"] as? [String] {
                    for fact in facts where !fact.isEmpty {
                        if !userMemory.importantFacts.contains(fact) {
                            userMemory.importantFacts.append(fact)
                            updated = true
                        }
                    }
                }
                
                if updated {
                    userMemory.lastUpdated = Date()
                    saveMemory()
                    NotificationCenter.default.post(name: .aiCoachContextDidChange, object: nil)
                }
            }
        } catch {
            print("Failed to parse extracted memory: \(error)")
        }
    }
    
    func addHobby(_ hobby: String) {
        guard !userMemory.hobbies.contains(hobby) else { return }
        userMemory.hobbies.append(hobby)
        userMemory.lastUpdated = Date()
        saveMemory()
        NotificationCenter.default.post(name: .aiCoachContextDidChange, object: nil)
    }
    
    func addGoal(_ goal: String) {
        guard !userMemory.goals.contains(goal) else { return }
        userMemory.goals.append(goal)
        userMemory.lastUpdated = Date()
        saveMemory()
        NotificationCenter.default.post(name: .aiCoachContextDidChange, object: nil)
    }
    
    func addStressor(_ stressor: String) {
        guard !userMemory.stressors.contains(stressor) else { return }
        userMemory.stressors.append(stressor)
        userMemory.lastUpdated = Date()
        saveMemory()
        NotificationCenter.default.post(name: .aiCoachContextDidChange, object: nil)
    }
    
    func addCopingStrategy(_ strategy: String) {
        guard !userMemory.copingStrategies.contains(strategy) else { return }
        userMemory.copingStrategies.append(strategy)
        userMemory.lastUpdated = Date()
        saveMemory()
        NotificationCenter.default.post(name: .aiCoachContextDidChange, object: nil)
    }
    
    func addImportantFact(_ fact: String) {
        guard !userMemory.importantFacts.contains(fact) else { return }
        userMemory.importantFacts.append(fact)
        userMemory.lastUpdated = Date()
        saveMemory()
        NotificationCenter.default.post(name: .aiCoachContextDidChange, object: nil)
    }
    
    func removeHobby(_ hobby: String) {
        userMemory.hobbies.removeAll { $0 == hobby }
        userMemory.lastUpdated = Date()
        saveMemory()
    }
    
    func removeGoal(_ goal: String) {
        userMemory.goals.removeAll { $0 == goal }
        userMemory.lastUpdated = Date()
        saveMemory()
    }
    
    func clearAllMemory() {
        userMemory = AICoachMemory()
        saveMemory()
    }
    
    // MARK: - Premium Features Check
    
    func hasPremiumFeatures() -> Bool {
        return SubscriptionManager.shared.currentTier == .premium
    }
}

extension Notification.Name {
    static let aiCoachContextDidChange = Notification.Name("AICoachContextDidChange")
}


