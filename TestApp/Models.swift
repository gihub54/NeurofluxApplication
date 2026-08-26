import Foundation

// MARK: - Suggestion With Feedback
struct SuggestionWithFeedback: Identifiable, Codable {
    let id: UUID
    var text: String
    var feedback: SuggestionFeedback?
    var isArchived: Bool
    var sourceId: String?
    var tipId: String?
    
    init(id: UUID = UUID(), text: String, feedback: SuggestionFeedback? = nil, isArchived: Bool = false, sourceId: String? = nil, tipId: String? = nil) {
        self.id = id
        self.text = text
        self.feedback = feedback
        self.isArchived = isArchived
        self.sourceId = sourceId
        self.tipId = tipId
    }
}

// MARK: - Suggestion Feedback
struct SuggestionFeedback: Codable {
    let rating: Double
    let comment: String
    let date: Date
    
    init(rating: Double, comment: String = "", date: Date = Date()) {
        self.rating = rating
        self.comment = comment
        self.date = date
    }
}

// MARK: - Life Aspect Model
struct LifeAspect: Identifiable, Codable {
    let id: UUID
    var title: String
    var description: String
    var score: Double
    var suggestions: [SuggestionWithFeedback]
    var category: Category
    
    enum Category: String, Codable, CaseIterable {
        case socialInteraction = "Social Interaction"
        case hobbiesActivities = "Hobbies & Activities"
        case routine = "Routine"
        case healthNutrition = "Health & Nutrition"
        case education = "Education"
        case physicalActivity = "Physical Activity"
        case creativeOutlet = "Creative Outlet"
        case basicSelfCare = "Basic Self-Care"
        case futurePlanning = "Future Planning"
        case livingSpace = "Living Space"
        
        var icon: String {
            switch self {
            case .socialInteraction: return "person.3.fill"
            case .hobbiesActivities: return "paintpalette.fill"
            case .routine: return "clock.fill"
            case .healthNutrition: return "heart.circle.fill"
            case .education: return "book.fill"
            case .physicalActivity: return "figure.walk"
            case .creativeOutlet: return "wand.and.stars"
            case .basicSelfCare: return "leaf.fill"
            case .futurePlanning: return "calendar.badge.clock"
            case .livingSpace: return "house.fill"
            }
        }
        
        var color: String {
            switch self {
            case .socialInteraction: return "blue"
            case .hobbiesActivities: return "orange"
            case .routine: return "indigo"
            case .healthNutrition: return "pink"
            case .education: return "purple"
            case .physicalActivity: return "green"
            case .creativeOutlet: return "yellow"
            case .basicSelfCare: return "mint"
            case .futurePlanning: return "teal"
            case .livingSpace: return "brown"
            }
        }
    }
    
    init(
        id: UUID = UUID(),
        title: String,
        description: String,
        score: Double,
        suggestions: [SuggestionWithFeedback],
        category: Category
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.score = score
        self.suggestions = suggestions
        self.category = category
    }
    
    var activeSuggestions: [SuggestionWithFeedback] {
        suggestions.filter { !$0.isArchived }
    }
    
    var archivedSuggestions: [SuggestionWithFeedback] {
        suggestions.filter { $0.isArchived }
    }
}

// MARK: - Daily Entry Model
struct DailyEntry: Identifiable, Codable {
    let id: UUID
    let date: Date
    var moodScore: Double
    var comment: String
    
    init(
        id: UUID = UUID(),
        date: Date = Date(),
        moodScore: Double,
        comment: String = ""
    ) {
        self.id = id
        self.date = date
        self.moodScore = moodScore
        self.comment = comment
    }
}

// MARK: - Practical Tip (for Insights)
struct PracticalTipData: Codable {
    let title: String
    let description: String
    let icon: String
    let color: String
}

// MARK: - Mental Health Analysis
struct MentalHealthAnalysis: Codable {
    let userInput: String
    let aspects: [LifeAspect]
    let overallSummary: String
    let createdAt: Date
    var stressInsights: [String]?
    var practicalTips: [PracticalTipData]?
    var whyChangesByCategory: [String: String]?
    
    init(
        userInput: String,
        aspects: [LifeAspect],
        overallSummary: String,
        createdAt: Date = Date(),
        stressInsights: [String]? = nil,
        practicalTips: [PracticalTipData]? = nil,
        whyChangesByCategory: [String: String]? = nil
    ) {
        self.userInput = userInput
        self.aspects = aspects
        self.overallSummary = overallSummary
        self.createdAt = createdAt
        self.stressInsights = stressInsights
        self.practicalTips = practicalTips
        self.whyChangesByCategory = whyChangesByCategory
    }
}

// MARK: - AI Coach Memory Model
struct AICoachMemory: Codable {
    var importantFacts: [String]
    var hobbies: [String]
    var goals: [String]
    var stressors: [String]
    var copingStrategies: [String]
    var lastAnalysisPrompt: String?
    var lastUpdated: Date
    
    init(
        importantFacts: [String] = [],
        hobbies: [String] = [],
        goals: [String] = [],
        stressors: [String] = [],
        copingStrategies: [String] = [],
        lastAnalysisPrompt: String? = nil,
        lastUpdated: Date = Date()
    ) {
        self.importantFacts = importantFacts
        self.hobbies = hobbies
        self.goals = goals
        self.stressors = stressors
        self.copingStrategies = copingStrategies
        self.lastAnalysisPrompt = lastAnalysisPrompt
        self.lastUpdated = lastUpdated
    }
}

// MARK: - AI Coach Personality Settings
struct AICoachPersonality: Codable {
    var directness: Double
    var empathyLevel: Double
    var detailLevel: Double
    
    init(
        directness: Double = 5.0,
        empathyLevel: Double = 8.0,
        detailLevel: Double = 6.0
    ) {
        self.directness = directness
        self.empathyLevel = empathyLevel
        self.detailLevel = detailLevel
    }
    
    var directnessDescription: String {
        switch directness {
        case 1...3: return "Gentle & Encouraging"
        case 4...6: return "Balanced & Supportive"
        case 7...10: return "Direct & Honest"
        default: return "Balanced"
        }
    }
    
    var empathyDescription: String {
        switch empathyLevel {
        case 1...3: return "Practical & Solution-focused"
        case 4...6: return "Understanding & Caring"
        case 7...10: return "Deeply Empathetic"
        default: return "Understanding"
        }
    }
    
    var detailDescription: String {
        switch detailLevel {
        case 1...3: return "Brief & Concise"
        case 4...6: return "Moderate Detail"
        case 7...10: return "Thorough & In-depth"
        default: return "Moderate"
        }
    }
}

// MARK: - Calendar Event Model
struct CalendarEvent: Identifiable, Codable {
    let id: UUID
    var title: String
    var description: String
    var startDate: Date
    var endDate: Date?
    var category: EventCategory
    
    enum EventCategory: String, Codable, CaseIterable {
        case unspecified = "Unspecified"
        case therapy = "Therapy"
        case appointment = "Appointment"
        case exercise = "Exercise"
        case social = "Social"
        case selfCare = "Self-Care"
        case other = "Other"
        
        var icon: String {
            switch self {
            case .unspecified: return ""
            case .therapy: return "person.crop.circle.badge.checkmark"
            case .appointment: return "calendar.badge.clock"
            case .exercise: return "figure.run"
            case .social: return "person.2.fill"
            case .selfCare: return "heart.circle.fill"
            case .other: return "calendar"
            }
        }
        
        var color: String {
            switch self {
            case .unspecified: return "gray"
            case .therapy: return "purple"
            case .appointment: return "blue"
            case .exercise: return "green"
            case .social: return "orange"
            case .selfCare: return "pink"
            case .other: return "teal"
            }
        }
    }
    
    init(
        id: UUID = UUID(),
        title: String,
        description: String = "",
        startDate: Date,
        endDate: Date? = nil,
        category: EventCategory
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.startDate = startDate
        self.endDate = endDate
        self.category = category
    }
    
    var isUpcoming: Bool {
        startDate > Date()
    }
    
    var isPast: Bool {
        if let endDate = endDate {
            return endDate < Date()
        }
        return startDate < Date()
    }
    
    var isToday: Bool {
        Calendar.current.isDateInToday(startDate)
    }
    
    var hasEndTime: Bool {
        endDate != nil
    }
    
    var durationMinutes: Int? {
        guard let endDate = endDate else { return nil }
        return Int(endDate.timeIntervalSince(startDate) / 60)
    }
}

