import Foundation
import SwiftUI

@MainActor
final class MentalHealthViewModel: ObservableObject {
    static let analysisDidUpdateNotification = Notification.Name("MentalHealthAnalysisDidUpdate")
    
    @Published var userInput: String = ""
    @Published var isAnalyzing: Bool = false
    @Published var currentAnalysis: MentalHealthAnalysis?
    @Published var lifeAspects: [LifeAspect] = []
    @Published var errorMessage: String?
    @Published var lastAnalysisPrompt: String?
    
    private let client: LLMClient
    private let storageKey = "mental_health_analysis"
    private let promptStorageKey = "last_analysis_prompt"
    
    init() {
        // Backend URL - Railway production
        let backendURL = URL(string: "https://neuroflux-production-00ba.up.railway.app/api/chat")!
        self.client = LLMClient(
            apiKey: "",
            model: "gpt-4o-mini",
            endpoint: backendURL,
            useAuth: false
        )
        
        loadSavedAnalysis()
        loadLastPrompt()
    }
    
    func canPerformAnalysis() -> (can: Bool, reason: String?) {
        return SubscriptionManager.shared.canPerformAnalysis()
    }
    
    func analyzeProblems() async {
        let input = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else { return }
        
        isAnalyzing = true
        errorMessage = nil
        
        // Save the prompt
        lastAnalysisPrompt = input
        saveLastPrompt()
        
        let (systemPrompt, userContent) = createAnalysisMessages(userInput: input)
        
        do {
            let messages = [
                LLMMessage(role: "system", content: systemPrompt),
                LLMMessage(role: "user", content: userContent)
            ]
            let stream = try client.streamChat(messages: messages)
            
            var fullResponse = ""
            for try await delta in stream {
                fullResponse += delta
            }
            
            if fullResponse.isEmpty {
                errorMessage = "No response received from server. Check that backend is running on http://localhost:3000"
                isAnalyzing = false
                return
            }
            
            let analysis = parseAnalysisResponse(fullResponse, userInput: input)
            currentAnalysis = analysis
            lifeAspects = analysis.aspects
            saveAnalysis()
            
            NotificationCenter.default.post(name: MentalHealthViewModel.analysisDidUpdateNotification, object: nil)
            
            SubscriptionManager.shared.recordAnalysis()
            
        } catch let error as LLMClientError {
            switch error {
            case .missingAPIKey:
                errorMessage = "API key missing. Check backend configuration (.env file)"
            case .badHTTPStatus(let code, let message):
                errorMessage = "Server error (\(code)): \(message)"
            }
            print("LLMClientError details: \(error)")
        } catch {
            errorMessage = "Failed to analyze: \(error.localizedDescription)\n\nMake sure backend is running: npm start"
            print("Full error: \(error)")
        }
        
        isAnalyzing = false
    }
    
    func updateAspectScore(aspectId: UUID, newScore: Double) {
        if let index = lifeAspects.firstIndex(where: { $0.id == aspectId }) {
            lifeAspects[index].score = newScore
            
            if var analysis = currentAnalysis {
                analysis = MentalHealthAnalysis(
                    userInput: analysis.userInput,
                    aspects: lifeAspects,
                    overallSummary: analysis.overallSummary,
                    createdAt: analysis.createdAt,
                    stressInsights: analysis.stressInsights,
                    practicalTips: analysis.practicalTips,
                    whyChangesByCategory: analysis.whyChangesByCategory
                )
                currentAnalysis = analysis
                saveAnalysis()
            }
            
            NotificationCenter.default.post(name: .aiCoachContextDidChange, object: nil)
            NotificationCenter.default.post(name: MentalHealthViewModel.analysisDidUpdateNotification, object: nil)
        }
    }
    
    func addSuggestionFeedback(aspectId: UUID, suggestionId: UUID, rating: Double, comment: String) {
        if let aspectIndex = lifeAspects.firstIndex(where: { $0.id == aspectId }),
           let suggestionIndex = lifeAspects[aspectIndex].suggestions.firstIndex(where: { $0.id == suggestionId }) {
            
            let feedback = SuggestionFeedback(rating: rating, comment: comment)
            lifeAspects[aspectIndex].suggestions[suggestionIndex].feedback = feedback
            lifeAspects[aspectIndex].suggestions[suggestionIndex].isArchived = true
            
            if var analysis = currentAnalysis {
                analysis = MentalHealthAnalysis(
                    userInput: analysis.userInput,
                    aspects: lifeAspects,
                    overallSummary: analysis.overallSummary,
                    createdAt: analysis.createdAt,
                    stressInsights: analysis.stressInsights,
                    practicalTips: analysis.practicalTips,
                    whyChangesByCategory: analysis.whyChangesByCategory
                )
                currentAnalysis = analysis
                saveAnalysis()
            }
        }
    }
    
    func requestNextSuggestionsBatch(aspectId: UUID) async -> (steps: [String], tips: [HealthTip], whyThisChange: String, suggestedScore: Double)? {
        guard let aspectIndex = lifeAspects.firstIndex(where: { $0.id == aspectId }) else { return nil }
        let aspect = lifeAspects[aspectIndex]
        
        let shownTipIds = Set(aspect.suggestions.compactMap { $0.tipId })
        let tips = HealthTipBank.randomTips(for: aspect.category, count: 3, excludingTipIds: shownTipIds, isSwedish: isSwedishForTips)
        
        guard !tips.isEmpty else { return nil }
        
        let isSwedish = isSwedishForTips
        let steps = tips.map { $0.text(isSwedish: isSwedish) }
        let whyThisChange = isSwedish
            ? "Dessa förslag kommer från evidensbaserade källor och kan hjälpa dig att ta nästa steg."
            : "These suggestions come from evidence-based sources and can help you take the next step."
        let suggestedScore = min(aspect.score + 1, 10)
        
        return (steps, tips, whyThisChange, suggestedScore)
    }
    
    private var isSwedishForTips: Bool {
        (UserDefaults.standard.string(forKey: "app_language") ?? "sv") == "sv"
    }
    
    private func createNextBatchPrompt(aspect: LifeAspect) -> String {
        let context = currentAnalysis.map { "Overall context: \($0.overallSummary)" } ?? ""
        let previousSteps = aspect.suggestions.prefix(5).map(\.text).joined(separator: "\n- ")
        return """
        You are a mental health assistant. The user has updated their self-assessed score for one life area. Generate a set of 2-3 personalized suggestions for the SAME area.
        
        IMPORTANT: If the score is low (1-5), give basic, foundational steps – it is fine to suggest simpler or similar steps again. If the score is higher (6-10), give more advanced next steps.
        
        \(context)
        
        Life area: \(aspect.title) (\(aspect.category.rawValue))
        Description: \(aspect.description)
        Current score: \(Int(aspect.score))/10
        
        Previous suggestions (for context – user may need similar basic steps again if they lowered their score):
        - \(previousSteps)
        
        Respond in this EXACT format (use the same language as the summary above for WHY_THIS_CHANGE and SUGGESTIONS):
        WHY_THIS_CHANGE: [1-2 sentences explaining why these next steps help]
        SUGGESTIONS:
        - [New step 1]
        - [New step 2]
        - [New step 3]
        SUGGESTED_SCORE: [Number 1-10, typically current + 1 or 2, max 10]
        """
    }
    
    private func parseNextBatchResponse(_ response: String, currentScore: Double) -> (steps: [String], whyThisChange: String, suggestedScore: Double)? {
        var why = ""
        var steps: [String] = []
        var score = min(currentScore + 2, 10)
        
        let lines = response.components(separatedBy: .newlines)
        var inSuggestions = false
        
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("WHY_THIS_CHANGE:") {
                inSuggestions = false
                why = trimmed.replacingOccurrences(of: "WHY_THIS_CHANGE:", with: "").trimmingCharacters(in: .whitespaces)
            } else if trimmed.hasPrefix("SUGGESTIONS:") {
                inSuggestions = true
            } else if inSuggestions && (trimmed.hasPrefix("-") || trimmed.hasPrefix("•")) {
                let step = trimmed
                    .replacingOccurrences(of: "^[-•]\\s*", with: "", options: .regularExpression)
                    .trimmingCharacters(in: .whitespaces)
                if !step.isEmpty { steps.append(step) }
            } else if trimmed.hasPrefix("SUGGESTED_SCORE:") {
                inSuggestions = false
                let numPart = trimmed.replacingOccurrences(of: "SUGGESTED_SCORE:", with: "").trimmingCharacters(in: .whitespaces)
                if let n = Double(numPart.split(separator: " ").first ?? Substring(numPart)) {
                    score = min(max(n, 1), 10)
                }
            }
        }
        
        if steps.isEmpty { return nil }
        return (steps, why.isEmpty ? "These steps build on what you've already applied." : why, score)
    }
    
    func generateNewSuggestions(aspectId: UUID, userFeedback: String) async {
        guard let aspectIndex = lifeAspects.firstIndex(where: { $0.id == aspectId }) else { return }
        
        let aspect = lifeAspects[aspectIndex]
        let shownTipIds = Set(aspect.suggestions.compactMap { $0.tipId })
        let tips = HealthTipBank.randomTips(for: aspect.category, count: 3, excludingTipIds: shownTipIds, isSwedish: isSwedishForTips)
        
        for tip in tips {
            let suggestion = SuggestionWithFeedback(text: tip.text(isSwedish: isSwedishForTips), sourceId: tip.sourceId, tipId: tip.id)
            lifeAspects[aspectIndex].suggestions.insert(suggestion, at: 0)
        }
        
        if var analysis = currentAnalysis {
            analysis = MentalHealthAnalysis(
                userInput: analysis.userInput,
                aspects: lifeAspects,
                overallSummary: analysis.overallSummary,
                createdAt: analysis.createdAt,
                stressInsights: analysis.stressInsights,
                practicalTips: analysis.practicalTips,
                whyChangesByCategory: analysis.whyChangesByCategory
            )
            currentAnalysis = analysis
            saveAnalysis()
        }
        
        NotificationCenter.default.post(name: MentalHealthViewModel.analysisDidUpdateNotification, object: nil)
    }
    
    func replaceSuggestionsForAspect(aspectId: UUID, with texts: [String]) {
        replaceSuggestionsForAspect(aspectId: aspectId, with: texts.map { (text: $0, sourceId: nil as String?, tipId: nil as String?) })
    }
    
    func replaceSuggestionsForAspect(aspectId: UUID, with tips: [HealthTip]) {
        let isSwedish = (UserDefaults.standard.string(forKey: "app_language") ?? "sv") == "sv"
        let suggestions = tips.map { tip in
            (text: tip.text(isSwedish: isSwedish), sourceId: tip.sourceId, tipId: tip.id)
        }
        replaceSuggestionsForAspect(aspectId: aspectId, with: suggestions)
    }
    
    private func replaceSuggestionsForAspect(aspectId: UUID, with suggestions: [(text: String, sourceId: String?, tipId: String?)]) {
        guard let aspectIndex = lifeAspects.firstIndex(where: { $0.id == aspectId }) else { return }
        
        let newSuggestions = suggestions.map { s in
            SuggestionWithFeedback(text: s.text, sourceId: s.sourceId, tipId: s.tipId)
        }
        lifeAspects[aspectIndex].suggestions = newSuggestions
        
        if var analysis = currentAnalysis {
            analysis = MentalHealthAnalysis(
                userInput: analysis.userInput,
                aspects: lifeAspects,
                overallSummary: analysis.overallSummary,
                createdAt: analysis.createdAt,
                stressInsights: analysis.stressInsights,
                practicalTips: analysis.practicalTips,
                whyChangesByCategory: analysis.whyChangesByCategory
            )
            currentAnalysis = analysis
            saveAnalysis()
            NotificationCenter.default.post(name: MentalHealthViewModel.analysisDidUpdateNotification, object: nil)
        }
    }
    
    private func createNewSuggestionsPrompt(aspect: LifeAspect, userFeedback: String) -> String {
        let existingSuggestions = aspect.suggestions.map { $0.text }.joined(separator: "\n- ")
        
        return """
        You are a mental health assistant. Based on user feedback, generate 2-3 NEW alternative suggestions for the SAME category.
        
        IMPORTANT: All suggestions MUST be about \(aspect.category.rawValue) - \(aspect.title).
        
        Aspect: \(aspect.title) (\(aspect.category.rawValue))
        Description: \(aspect.description)
        Current Score: \(Int(aspect.score))/10
        
        Existing suggestions that were tried:
        - \(existingSuggestions)
        
        User feedback:
        "\(userFeedback)"
        
        Generate 2-3 NEW, DIFFERENT suggestions for \(aspect.category.rawValue) that:
        1. Stay focused on \(aspect.title)
        2. Are more accommodating or easier to implement than previous suggestions
        3. Address the user's feedback
        4. Are specific and actionable
        
        Provide your response as a simple list:
        - [New suggestion 1]
        - [New suggestion 2]
        - [New suggestion 3]
        """
    }
    
    private func parseNewSuggestions(_ response: String) -> [String] {
        var suggestions: [String] = []
        
        let lines = response.components(separatedBy: .newlines)
        for line in lines {
            let trimmedLine = line.trimmingCharacters(in: .whitespaces)
            if trimmedLine.hasPrefix("-") || trimmedLine.hasPrefix("•") {
                let suggestion = trimmedLine
                    .replacingOccurrences(of: "^[-•]\\s*", with: "", options: .regularExpression)
                    .trimmingCharacters(in: .whitespaces)
                if !suggestion.isEmpty {
                    suggestions.append(suggestion)
                }
            }
        }
        
        return suggestions
    }
    
    func restoreSuggestion(aspectId: UUID, suggestionId: UUID) {
        if let aspectIndex = lifeAspects.firstIndex(where: { $0.id == aspectId }),
           let suggestionIndex = lifeAspects[aspectIndex].suggestions.firstIndex(where: { $0.id == suggestionId }) {
            
            lifeAspects[aspectIndex].suggestions[suggestionIndex].isArchived = false
            
            if var analysis = currentAnalysis {
                analysis = MentalHealthAnalysis(
                    userInput: analysis.userInput,
                    aspects: lifeAspects,
                    overallSummary: analysis.overallSummary,
                    createdAt: analysis.createdAt,
                    stressInsights: analysis.stressInsights,
                    practicalTips: analysis.practicalTips,
                    whyChangesByCategory: analysis.whyChangesByCategory
                )
                currentAnalysis = analysis
                saveAnalysis()
            }
        }
    }
    
    func reset() {
        userInput = ""
        currentAnalysis = nil
        lifeAspects = []
        errorMessage = nil
    }
    
    private func createAnalysisMessages(userInput: String) -> (system: String, user: String) {
        let supplementary = buildSupplementaryContext()
        let userContent = """
        USER'S DESCRIPTION (this text ALONE determines your output language – write EVERYTHING in this same language):
        
        "\(userInput)"
        \(supplementary)
        """
        
        let systemPrompt = """
        You are a mental health assistant.
        
        ═══════════════════════════════════════════════════════════════
        OUTPUT LANGUAGE – HIGHEST PRIORITY (read first):
        Write 100% of your response in the SAME language as the user's description. If the description is in Swedish (words like jag, har, mår, känslor, stress, livet) → write EVERYTHING in Swedish. If in English → write in English.
        The supplementary context (journal, AI Coach) may be in a DIFFERENT language – IGNORE its language completely. Use it only for content ideas.
        Keep ASPECT: and CATEGORY: headers in English. All other text must match the user's description language.
        ═══════════════════════════════════════════════════════════════
        
        ISOLATED REQUEST: There are NO previous prompts or analyses in this conversation. Do not reference any prior messages. Base your analysis ONLY on what the user provides in this single request.
        
        Provide your response in this EXACT format:
        
        ASPECT: [Category]
        TITLE: [Short title]
        DESCRIPTION: [Brief description]
        SCORE: [Number 1-10]
        SUGGESTIONS:
        - [Suggestion 1]
        - [Suggestion 2]
        - [Suggestion 3]
        
        ASPECT: [Next category]
        ...
        
        Categories to use (provide ALL 10). CRITICAL: For each "ASPECT:" line you MUST write exactly one of these English names (copy exactly): Social Interaction, Hobbies & Activities, Routine, Health & Nutrition, Education, Physical Activity, Creative Outlet, Basic Self-Care, Future Planning, Living Space. Do not translate the ASPECT: category name – the app needs it in English.
        
        CRITICAL – TITLE rules: Each TITLE must be a concrete, meaningful short title in the SAME language as the user's description. If Swedish → use Swedish titles (e.g. "Sociala kontakter", "Sömnkvalitet", "Boendemiljö"). If English → use English (e.g. "Social Connections", "Sleep Quality"). NEVER use placeholder or meta-titles like "Ingen nämnd påverkan", "No mentioned impact", "Not specified", "Ej nämnd", "Unmentioned" or similar. Even when the user did not mention a category, give it a normal, descriptive title for that life area.
        
        You MUST provide exactly 10 aspects, one for each category. Tailor the scores and suggestions to the user's specific situation.
        Score meanings: 1-3 = Critical, 4-6 = Needs improvement, 7-8 = Good, 9-10 = Excellent
        IMPORTANT: Vary the scores based on what the user describes - don't use the same score for everything!
        
        After all aspects, provide a detailed summary (4-6 sentences):
        SUMMARY: [Provide a comprehensive overall analysis that:
        1. Identifies the main patterns and themes from their situation
        2. Highlights their strongest areas and biggest challenges
        3. Explains how these different aspects interconnect and affect each other
        4. Offers perspective on their overall mental health journey
        5. Ends with genuine encouragement and hope
        CRITICAL: In the SUMMARY, always address the person directly as "you" (never "the user", "they", or third person). Never refer to yourself: do not use "I", "we", "Jag", "jag förstår", or similar. The summary must only describe and speak about the user. Use a warm, supportive, and gently encouraging tone – as if speaking to them in person. \(summaryToneInstruction)]
        
        MANDATORY – You MUST include these three sections. They are REQUIRED for every response. Never omit STRESS_INSIGHTS or PRACTICAL_TIPS.
        
        STRESS_INSIGHTS:
        1. [One short personalized insight about their situation]
        2. [Second short insight]
        3. [Third short insight]
        
        PRACTICAL_TIPS:
        TIP:
        TITLE: [Short tip title]
        DESCRIPTION: [2-3 sentences, concrete and kind]
        ICON: [SF Symbol name, e.g. brain.head.profile, person.2.fill, figure.walk]
        COLOR: [exactly one of: purple, blue, green, orange, mint, pink]
        TIP:
        TITLE: ...
        DESCRIPTION: ...
        ICON: ...
        COLOR: ...
        (Provide 4-6 TIP blocks. Required – always include at least 4.)
        
        WHY_CHANGES:
        CATEGORY: Social Interaction
        WHY: [1-2 sentences why improving this area matters for them]
        CATEGORY: Hobbies & Activities
        WHY: ...
        CATEGORY: Routine
        WHY: ...
        CATEGORY: Health & Nutrition
        WHY: ...
        CATEGORY: Education
        WHY: ...
        CATEGORY: Physical Activity
        WHY: ...
        CATEGORY: Creative Outlet
        WHY: ...
        CATEGORY: Basic Self-Care
        WHY: ...
        CATEGORY: Future Planning
        WHY: ...
        CATEGORY: Living Space
        WHY: ...
        
        \(languageInstruction)
        For STRESS_INSIGHTS, PRACTICAL_TIPS (TITLE and DESCRIPTION), and WHY_CHANGES (WHY lines), use the same language as SUMMARY.
        
        REMINDER: STRESS_INSIGHTS (exactly 3) and PRACTICAL_TIPS (4-6 tips) are ALWAYS required. Complete your full response including these sections – never truncate or omit them.
        """
        
        return (systemPrompt, userContent)
    }
    
    private func buildSupplementaryContext() -> String {
        var lines: [String] = []
        
        if let data = UserDefaults.standard.data(forKey: "ai_coach_memory"),
           let memory = try? JSONDecoder().decode(AICoachMemory.self, from: data) {
            let hasData = !memory.hobbies.isEmpty || !memory.goals.isEmpty ||
                !memory.stressors.isEmpty || !memory.copingStrategies.isEmpty ||
                !memory.importantFacts.isEmpty
            if hasData {
                lines.append("")
                lines.append("Supplementary context (from user's profile and AI Coach – use for content only; IGNORE its language for your response):")
                if !memory.hobbies.isEmpty {
                    lines.append("- Hobbies/Interests: \(memory.hobbies.joined(separator: ", "))")
                }
                if !memory.goals.isEmpty {
                    lines.append("- Goals: \(memory.goals.joined(separator: ", "))")
                }
                if !memory.stressors.isEmpty {
                    lines.append("- Known stressors: \(memory.stressors.joined(separator: ", "))")
                }
                if !memory.copingStrategies.isEmpty {
                    lines.append("- Effective coping strategies: \(memory.copingStrategies.joined(separator: ", "))")
                }
                if !memory.importantFacts.isEmpty {
                    lines.append("- Important notes: \(memory.importantFacts.joined(separator: "; "))")
                }
            }
        }
        
        if let data = UserDefaults.standard.data(forKey: "daily_journal_entries"),
           let entries = try? JSONDecoder().decode([DailyEntry].self, from: data),
           !entries.isEmpty {
            let calendar = Calendar.current
            let cutoff = calendar.date(byAdding: .day, value: -14, to: Date()) ?? Date()
            let recent = entries
                .filter { $0.date >= cutoff && !$0.comment.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                .sorted { $0.date > $1.date }
                .prefix(5)
            if !recent.isEmpty {
                lines.append("")
                lines.append("Recent journal entries – use for content only; IGNORE their language for your response:")
                let formatter = DateFormatter()
                formatter.dateStyle = .short
                for e in recent {
                    lines.append("- \(formatter.string(from: e.date)): Mood \(Int(e.moodScore))/10 – \"\(e.comment.prefix(150))\(e.comment.count > 150 ? "…" : "")\"")
                }
            }
        }
        
        return lines.isEmpty ? "" : lines.joined(separator: "\n")
    }
    
    private var summaryToneInstruction: String {
        guard let data = UserDefaults.standard.data(forKey: "ai_coach_personality"),
              let personality = try? JSONDecoder().decode(AICoachPersonality.self, from: data) else {
            return "Prefer a gently encouraging tone by default."
        }
        switch personality.directness {
        case 1...3: return "Match the user's preference: use a particularly gentle, warm, and encouraging tone."
        case 4...6: return "Match the user's preference: use a balanced, supportive tone."
        case 7...10: return "Match the user's preference: you may be more direct and honest while still supportive."
        default: return "Prefer a gently encouraging tone."
        }
    }
    
    private var languageInstruction: String {
        return """
        LANGUAGE – CRITICAL: Determine the output language ONLY from the USER'S DESCRIPTION (the main text they just wrote). The supplementary context (journal, AI Coach profile) may be in a different language – IGNORE that for language choice. Write ALL output (TITLE, DESCRIPTION, SUGGESTIONS, SUMMARY, STRESS_INSIGHTS, PRACTICAL_TIPS, WHY_CHANGES) in the SAME language as the user's description.
        
        IF the description is mostly in English: respond ENTIRELY in NATURAL ENGLISH.
        IF the description is mostly in Swedish: respond ENTIRELY in NATURAL SWEDISH.
        
        Do NOT mix languages. Keep ASPECT: and CATEGORY: headers in English. Everything else must match the user's description language.
        """
    }
    
    private func trimAfterColon(_ line: String) -> String {
        if let idx = line.firstIndex(of: ":") {
            return String(line[line.index(after: idx)...]).trimmingCharacters(in: .whitespaces)
        }
        return line.trimmingCharacters(in: .whitespaces)
    }
    
    private func normalizeCategoryKey(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespaces)
        let lower = trimmed.lowercased()
        for category in LifeAspect.Category.allCases {
            if lower == category.rawValue.lowercased() || lower.contains(category.rawValue.lowercased()) {
                return category.rawValue
            }
        }
        return trimmed
    }
    
    private func parseAnalysisResponse(_ response: String, userInput: String) -> MentalHealthAnalysis {
        var aspects: [LifeAspect] = []
        var overallSummary = "Keep working on your mental health journey!"
        var stressInsights: [String] = []
        var practicalTips: [PracticalTipData] = []
        var whyChanges: [String: String] = [:]
        
        let lines = response.components(separatedBy: .newlines)
        var currentAspect: [String: Any] = [:]
        var currentSuggestions: [String] = []
        var inSummary = false
        var summaryLines: [String] = []
        var mode: String? = nil
        
        // Temporary holders for PRACTICAL_TIPS parsing
        var currentTipTitle: String = ""
        var currentTipDescription: String = ""
        var currentTipIcon: String = ""
        var currentTipColor: String = ""
        
        // Temporary holders for WHY_CHANGES parsing
        var currentWhyCategory: String = ""
        var currentWhyText: String = ""
        
        for line in lines {
            let trimmedLine = line.trimmingCharacters(in: .whitespaces)
            
            if trimmedLine.isEmpty {
                if mode == "PRACTICAL_TIPS", !currentTipTitle.isEmpty || !currentTipDescription.isEmpty {
                    let tip = PracticalTipData(
                        title: currentTipTitle,
                        description: currentTipDescription,
                        icon: currentTipIcon.isEmpty ? "lightbulb" : currentTipIcon,
                        color: currentTipColor.isEmpty ? "blue" : currentTipColor
                    )
                    practicalTips.append(tip)
                    currentTipTitle = ""
                    currentTipDescription = ""
                    currentTipIcon = ""
                    currentTipColor = ""
                } else if mode == "WHY_CHANGES", !currentWhyCategory.isEmpty, !currentWhyText.isEmpty {
                    whyChanges[currentWhyCategory] = currentWhyText
                    currentWhyCategory = ""
                    currentWhyText = ""
                }
                continue
            }
            
            let lineUpper = trimmedLine.uppercased()
            if lineUpper.hasPrefix("STRESS_INSIGHTS") || (lineUpper.contains("STRESS") && lineUpper.contains("INSIGHT")) {
                mode = "STRESS_INSIGHTS"
                continue
            }
            if lineUpper.hasPrefix("PRACTICAL_TIPS") || (lineUpper.contains("PRACTICAL") && lineUpper.contains("TIP")) {
                mode = "PRACTICAL_TIPS"
                continue
            }
            if lineUpper.hasPrefix("WHY_CHANGES") || (lineUpper.contains("WHY") && lineUpper.contains("CHANGE")) {
                if mode == "PRACTICAL_TIPS", !currentTipTitle.isEmpty || !currentTipDescription.isEmpty {
                    practicalTips.append(PracticalTipData(
                        title: currentTipTitle,
                        description: currentTipDescription,
                        icon: currentTipIcon.isEmpty ? "lightbulb" : currentTipIcon,
                        color: currentTipColor.isEmpty ? "blue" : currentTipColor
                    ))
                    currentTipTitle = ""
                    currentTipDescription = ""
                    currentTipIcon = ""
                    currentTipColor = ""
                }
                mode = "WHY_CHANGES"
                continue
            }
            
            if mode == "STRESS_INSIGHTS" {
                var insightText: String? = nil
                if let range = trimmedLine.range(of: #"^\d+[\.\):]\s*"#, options: .regularExpression) {
                    insightText = String(trimmedLine[range.upperBound...]).trimmingCharacters(in: .whitespaces)
                } else if trimmedLine.hasPrefix("-") || trimmedLine.hasPrefix("•") {
                    insightText = trimmedLine
                        .replacingOccurrences(of: "^[-•]\\s*", with: "", options: .regularExpression)
                        .trimmingCharacters(in: .whitespaces)
                }
                if let text = insightText, !text.isEmpty {
                    stressInsights.append(text)
                }
                continue
            }
            
            if mode == "PRACTICAL_TIPS" {
                if lineUpper.hasPrefix("TIP") {
                    if !currentTipTitle.isEmpty || !currentTipDescription.isEmpty {
                        let tip = PracticalTipData(
                            title: currentTipTitle,
                            description: currentTipDescription,
                            icon: currentTipIcon.isEmpty ? "lightbulb" : currentTipIcon,
                            color: currentTipColor.isEmpty ? "blue" : currentTipColor
                        )
                        practicalTips.append(tip)
                        currentTipTitle = ""
                        currentTipDescription = ""
                        currentTipIcon = ""
                        currentTipColor = ""
                    }
                    continue
                }
                if lineUpper.hasPrefix("TITLE") {
                    currentTipTitle = trimAfterColon(trimmedLine)
                    continue
                }
                if lineUpper.hasPrefix("DESCRIPTION") {
                    currentTipDescription = trimAfterColon(trimmedLine)
                    continue
                }
                if lineUpper.hasPrefix("ICON") {
                    currentTipIcon = trimAfterColon(trimmedLine)
                    continue
                }
                if lineUpper.hasPrefix("COLOR") {
                    currentTipColor = trimAfterColon(trimmedLine)
                    continue
                }
                if !currentTipDescription.isEmpty, !trimmedLine.isEmpty {
                    currentTipDescription += " " + trimmedLine
                }
                continue
            }
            
            if mode == "WHY_CHANGES" {
                if lineUpper.hasPrefix("CATEGORY") {
                    if !currentWhyCategory.isEmpty, !currentWhyText.isEmpty {
                        whyChanges[normalizeCategoryKey(currentWhyCategory)] = currentWhyText
                        currentWhyCategory = ""
                        currentWhyText = ""
                    }
                    currentWhyCategory = trimAfterColon(trimmedLine)
                    continue
                }
                if lineUpper.hasPrefix("WHY") {
                    currentWhyText = trimAfterColon(trimmedLine)
                    continue
                }
                if !currentWhyText.isEmpty, !trimmedLine.isEmpty {
                    currentWhyText += " " + trimmedLine
                }
                continue
            }
            
            // Default mode: original ASPECT/SUMMARY parsing
            if trimmedLine.hasPrefix("ASPECT:") {
                inSummary = false
                if !currentAspect.isEmpty {
                    if let aspect = createAspect(from: currentAspect, suggestions: currentSuggestions) {
                        aspects.append(aspect)
                    }
                    currentAspect = [:]
                    currentSuggestions = []
                }
                let categoryStr = trimmedLine.replacingOccurrences(of: "ASPECT:", with: "").trimmingCharacters(in: .whitespaces)
                currentAspect["category"] = categoryStr
            } else if trimmedLine.hasPrefix("TITLE:") {
                inSummary = false
                let title = trimmedLine.replacingOccurrences(of: "TITLE:", with: "").trimmingCharacters(in: .whitespaces)
                currentAspect["title"] = title
            } else if trimmedLine.hasPrefix("DESCRIPTION:") {
                inSummary = false
                let desc = trimmedLine.replacingOccurrences(of: "DESCRIPTION:", with: "").trimmingCharacters(in: .whitespaces)
                currentAspect["description"] = desc
            } else if trimmedLine.hasPrefix("SCORE:") {
                inSummary = false
                let scoreStr = trimmedLine.replacingOccurrences(of: "SCORE:", with: "").trimmingCharacters(in: .whitespaces)
                if let score = Double(scoreStr) {
                    currentAspect["score"] = score
                }
            } else if trimmedLine.hasPrefix("SUGGESTIONS:") {
                inSummary = false
                continue
            } else if trimmedLine.hasPrefix("-") || trimmedLine.hasPrefix("•") {
                if !inSummary {
                    let suggestion = trimmedLine
                        .replacingOccurrences(of: "^[-•]\\s*", with: "", options: .regularExpression)
                        .trimmingCharacters(in: .whitespaces)
                    if !suggestion.isEmpty {
                        currentSuggestions.append(suggestion)
                    }
                }
            } else if trimmedLine.hasPrefix("SUMMARY:") {
                inSummary = true
                let summaryStart = trimmedLine.replacingOccurrences(of: "SUMMARY:", with: "").trimmingCharacters(in: .whitespaces)
                if !summaryStart.isEmpty {
                    summaryLines.append(summaryStart)
                }
            } else if inSummary && !trimmedLine.isEmpty {
                summaryLines.append(trimmedLine)
            }
        }
        
        if !currentAspect.isEmpty {
            if let aspect = createAspect(from: currentAspect, suggestions: currentSuggestions) {
                aspects.append(aspect)
            }
        }
        
        if !summaryLines.isEmpty {
            overallSummary = summaryLines.joined(separator: " ")
        }
        
        // Flush any remaining PRACTICAL_TIPS / WHY_CHANGES items
        if mode == "PRACTICAL_TIPS", !currentTipTitle.isEmpty || !currentTipDescription.isEmpty {
            let tip = PracticalTipData(
                title: currentTipTitle,
                description: currentTipDescription,
                icon: currentTipIcon.isEmpty ? "lightbulb" : currentTipIcon,
                color: currentTipColor.isEmpty ? "blue" : currentTipColor
            )
            practicalTips.append(tip)
        } else if mode == "WHY_CHANGES", !currentWhyCategory.isEmpty, !currentWhyText.isEmpty {
            whyChanges[normalizeCategoryKey(currentWhyCategory)] = currentWhyText
        }
        
        if aspects.isEmpty {
            aspects = createFallbackAspects(userInput: userInput)
            let maxBlocks = SubscriptionManager.shared.currentTier.maxLifeBlocks
            overallSummary = "Based on your input, we've created an initial assessment across \(maxBlocks) key life areas. Each aspect has been evaluated and given personalized suggestions. Review each area to understand where you're doing well and where there's room for growth. Remember, mental health is a journey, and taking this first step shows strength and self-awareness. Small, consistent improvements in each area can lead to significant positive changes in your overall well-being."
        } else if aspects.count > SubscriptionManager.shared.currentTier.maxLifeBlocks {
            // Limit aspects to subscription tier
            aspects = Array(aspects.prefix(SubscriptionManager.shared.currentTier.maxLifeBlocks))
        }
        
        return MentalHealthAnalysis(
            userInput: userInput,
            aspects: aspects,
            overallSummary: overallSummary,
            stressInsights: stressInsights.isEmpty ? nil : stressInsights,
            practicalTips: practicalTips.isEmpty ? nil : practicalTips,
            whyChangesByCategory: whyChanges.isEmpty ? nil : whyChanges
        )
    }
    
    private static let placeholderTitlePatterns = [
        "ingen nämnd", "no mentioned", "not mentioned", "ej nämnd", "unmentioned",
        "ingen påverkan", "no impact", "not specified", "not discussed", "inte nämnd",
        "no specific", "ej specificerad", "ingen angiven", "none mentioned"
    ]
    
    private static let defaultTitlesByCategory: [LifeAspect.Category: String] = [
        .socialInteraction: "Social Connections",
        .hobbiesActivities: "Hobbies & Activities",
        .routine: "Daily Routine",
        .healthNutrition: "Health & Nutrition",
        .education: "Learning",
        .physicalActivity: "Physical Activity",
        .creativeOutlet: "Creativity",
        .basicSelfCare: "Self-Care",
        .futurePlanning: "Goals & Planning",
        .livingSpace: "Living Environment"
    ]
    
    private func sanitizeTitle(_ title: String, category: LifeAspect.Category) -> String {
        let lower = title.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        let isPlaceholder = Self.placeholderTitlePatterns.contains { lower.contains($0) }
        if isPlaceholder, let fallback = Self.defaultTitlesByCategory[category] {
            return fallback
        }
        return title.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private func createAspect(from data: [String: Any], suggestions: [String]) -> LifeAspect? {
        guard let rawTitle = data["title"] as? String,
              let description = data["description"] as? String,
              let score = data["score"] as? Double,
              let categoryStr = data["category"] as? String else {
            return nil
        }
        
        let category = mapCategory(categoryStr)
        let title = sanitizeTitle(rawTitle, category: category)
        
        let tips = HealthTipBank.randomTips(for: category, count: 3, excludingTipIds: [], isSwedish: isSwedishForTips)
        let suggestionObjects = tips.map { tip in
            SuggestionWithFeedback(text: tip.text(isSwedish: isSwedishForTips), sourceId: tip.sourceId, tipId: tip.id)
        }
        
        return LifeAspect(
            title: title,
            description: description,
            score: min(max(score, 1), 10),
            suggestions: suggestionObjects,
            category: category
        )
    }
    
    private func mapCategory(_ categoryStr: String) -> LifeAspect.Category {
        let lowercased = categoryStr.lowercased()
        
        if lowercased.contains("social interaction") || lowercased.contains("socialt") || lowercased.contains("umgänge") || lowercased.contains("social ") {
            return .socialInteraction
        }
        if lowercased.contains("hobbies") || lowercased.contains("activities") || lowercased.contains("fritid") || lowercased.contains("hobby") || lowercased.contains("aktiviteter") {
            return .hobbiesActivities
        }
        if lowercased.contains("health") || lowercased.contains("nutrition") || lowercased.contains("hälsa") || lowercased.contains("kost") || lowercased.contains("näring") {
            return .healthNutrition
        }
        if lowercased.contains("education") || lowercased.contains("learning") || lowercased.contains("utbildning") || lowercased.contains("lärande") || lowercased.contains("lära") {
            return .education
        }
        if lowercased.contains("physical activity") || lowercased.contains("exercise") || lowercased.contains("fysisk") || lowercased.contains("motion") || lowercased.contains("träning") || lowercased.contains("aktivitet") {
            return .physicalActivity
        }
        if lowercased.contains("creative") || lowercased.contains("kreativ") || lowercased.contains("skapande") {
            return .creativeOutlet
        }
        if lowercased.contains("self-care") || lowercased.contains("basic self-care") || lowercased.contains("egenvård") || lowercased.contains("hygien") || lowercased.contains("basal") {
            return .basicSelfCare
        }
        if lowercased.contains("future") || lowercased.contains("planning") || lowercased.contains("framtid") || lowercased.contains("planering") || lowercased.contains("mål") {
            return .futurePlanning
        }
        if lowercased.contains("living") || lowercased.contains("space") || lowercased.contains("home") || lowercased.contains("boende") || lowercased.contains("miljö") || lowercased.contains("hem") {
            return .livingSpace
        }
        if lowercased.contains("routine") || lowercased.contains("rutin") || lowercased.contains("vardag") {
            return .routine
        }
        
        return .routine
    }
    
    private func createFallbackAspects(userInput: String) -> [LifeAspect] {
        let isSwedish = isSwedishForTips
        let categories: [(String, String, Double, LifeAspect.Category)] = [
            ("Social Connections", "Your level of social interaction", 6.0, .socialInteraction),
            ("Hobbies", "Engaging in enjoyable activities", 4.0, .hobbiesActivities),
            ("Daily Routine", "Structure and consistency in your day", 5.0, .routine),
            ("Health & Diet", "Nutrition and health habits", 7.0, .healthNutrition),
            ("Learning", "Education and personal growth", 6.0, .education),
            ("Exercise", "Physical activity and movement", 5.0, .physicalActivity),
            ("Creativity", "Creative expression and outlets", 4.0, .creativeOutlet),
            ("Self-Care", "Basic hygiene and personal care", 7.0, .basicSelfCare),
            ("Goals", "Planning for the future", 5.0, .futurePlanning),
            ("Living Environment", "Your physical living space", 6.0, .livingSpace)
        ]
        
        let allAspects = categories.map { title, description, score, category in
            let tips = HealthTipBank.randomTips(for: category, count: 3, excludingTipIds: [], isSwedish: isSwedish)
            let suggestions = tips.map { tip in
                SuggestionWithFeedback(text: tip.text(isSwedish: isSwedish), sourceId: tip.sourceId, tipId: tip.id)
            }
            return LifeAspect(title: title, description: description, score: score, suggestions: suggestions, category: category)
        }
        
        let maxBlocks = SubscriptionManager.shared.currentTier.maxLifeBlocks
        return Array(allAspects.prefix(maxBlocks))
    }
    
    private func saveAnalysis() {
        guard let analysis = currentAnalysis else { return }
        
        if let encoded = try? JSONEncoder().encode(analysis) {
            UserDefaults.standard.set(encoded, forKey: storageKey)
        }
    }
    
    private func loadSavedAnalysis() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let analysis = try? JSONDecoder().decode(MentalHealthAnalysis.self, from: data) else {
            return
        }
        
        currentAnalysis = analysis
        lifeAspects = analysis.aspects
    }
    
    private func saveLastPrompt() {
        if let prompt = lastAnalysisPrompt {
            UserDefaults.standard.set(prompt, forKey: promptStorageKey)
        }
    }
    
    private func loadLastPrompt() {
        lastAnalysisPrompt = UserDefaults.standard.string(forKey: promptStorageKey)
    }
}

