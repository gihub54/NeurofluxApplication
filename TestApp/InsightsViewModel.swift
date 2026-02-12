import Foundation
import SwiftUI
import Combine

struct StressInsight: Identifiable {
    let id = UUID()
    let number: Int
    let text: String
}

struct ActionableTip: Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let icon: String
    let color: Color
}

struct LifeBlockAdjustment: Identifiable {
    let id = UUID()
    let aspectId: UUID
    let aspectTitle: String
    let category: LifeAspect.Category
    let currentScore: Double
    let suggestedScore: Double
    let whyThisChange: String
    let actionSteps: [String]
    var isApplied: Bool = false
}

struct NextSuggestionsBatch: Codable {
    let actionSteps: [String]
    let whyThisChange: String
    let suggestedScore: Double
    let availableAt: Date
}

private let COOLDOWN_HOURS = 24.0

@MainActor
final class InsightsViewModel: ObservableObject {
    @Published var stressInsights: [StressInsight] = []
    @Published var actionableTips: [ActionableTip] = []
    @Published var lifeBlockAdjustments: [LifeBlockAdjustment] = []
    
    private let mentalHealthVM: MentalHealthViewModel
    private let appliedStorageKey = "applied_adjustments"
    private let lastAppliedStorageKey = "insights_last_applied"
    private let nextBatchStorageKey = "insights_next_batch"
    private var cancellables = Set<AnyCancellable>()
    
    private var isSwedish: Bool { L10n.isSwedish }
    
    init(mentalHealthVM: MentalHealthViewModel) {
        self.mentalHealthVM = mentalHealthVM
        generateInsights()
        loadAppliedAdjustments()
        
        NotificationCenter.default.publisher(for: MentalHealthViewModel.analysisDidUpdateNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.generateInsights()
                self?.loadAppliedAdjustments()
            }
            .store(in: &cancellables)
    }
    
    private var lastAppliedAt: [UUID: Date] {
        get {
            guard let data = UserDefaults.standard.data(forKey: lastAppliedStorageKey),
                  let raw = try? JSONDecoder().decode([String: Date].self, from: data) else { return [:] }
            var result: [UUID: Date] = [:]
            for (key, value) in raw where UUID(uuidString: key) != nil {
                result[UUID(uuidString: key)!] = value
            }
            return result
        }
        set {
            let raw = Dictionary(uniqueKeysWithValues: newValue.map { ($0.key.uuidString, $0.value) })
            if let data = try? JSONEncoder().encode(raw) { UserDefaults.standard.set(data, forKey: lastAppliedStorageKey) }
        }
    }
    
    private var storedNextBatches: [UUID: NextSuggestionsBatch] {
        get {
            guard let data = UserDefaults.standard.data(forKey: nextBatchStorageKey),
                  let raw = try? JSONDecoder().decode([String: NextSuggestionsBatch].self, from: data) else { return [:] }
            var result: [UUID: NextSuggestionsBatch] = [:]
            for (key, value) in raw where UUID(uuidString: key) != nil {
                result[UUID(uuidString: key)!] = value
            }
            return result
        }
        set {
            let raw = Dictionary(uniqueKeysWithValues: newValue.map { ($0.key.uuidString, $0.value) })
            if let data = try? JSONEncoder().encode(raw) { UserDefaults.standard.set(data, forKey: nextBatchStorageKey) }
        }
    }
    
    func generateInsights() {
        if let analysis = mentalHealthVM.currentAnalysis {
            if let insights = analysis.stressInsights, !insights.isEmpty {
                stressInsights = insights.enumerated().map { index, text in
                    StressInsight(number: index + 1, text: text)
                }
            } else {
                stressInsights = defaultStressInsights()
            }
            
            if let tips = analysis.practicalTips, !tips.isEmpty {
                actionableTips = tips.map { tip in
                    ActionableTip(
                        title: tip.title,
                        description: tip.description,
                        icon: validatedIcon(tip.icon, title: tip.title),
                        color: colorFromName(tip.color)
                    )
                }
            } else {
                actionableTips = defaultActionableTips()
            }
        } else {
            stressInsights = defaultStressInsights()
            actionableTips = defaultActionableTips()
        }
        
        generateLifeBlockAdjustments()
    }
    
    private func defaultStressInsights() -> [StressInsight] {
        if isSwedish {
            return [
                StressInsight(number: 1, text: "Din stressnivå visar att mental hälsa är ett viktigt område, särskilt med tanke på påverkan av social isolering. Att stärka sociala kontakter och egenvård kan skapa en bättre grund för andra livsområden."),
                StressInsight(number: 2, text: "En bättre balans i vardagen, till exempel med mindfulness och planerade pauser, kan ge förändring. Att prioritera hanterbara uppgifter ökar känslan av framsteg och kan gradvis sänka stressen."),
                StressInsight(number: 3, text: "Små förbättringar i vardagen är ett bra steg. Att uppmärksamma och bygga vidare på det som redan fungerar kan ge mer stabilitet och växa över tid.")
            ]
        }
        return [
            StressInsight(number: 1, text: "Your stress levels reveal that mental health is a critical area, especially considering the impact of social isolation. Fostering social connections and engaging in self-care practices, it's essential to address your mental well-being as a priority to create a strong foundation for other life areas."),
            StressInsight(number: 2, text: "Achieving a balance in your stress management practices, such as mindfulness and scheduled breaks, can lead to shifts. Prioritizing manageable tasks can enhance your confidence and create a sense of accomplishment, helping to gradually lower your stress levels."),
            StressInsight(number: 3, text: "While you don't have any well-managed areas currently, acknowledging small improvements in stress management can be a step in the right direction. Embracing this progress in small ways could inspire further growth and stability.")
        ]
    }
    
    private func generateLifeBlockAdjustments() {
        guard !mentalHealthVM.lifeAspects.isEmpty else { return }
        
        let now = Date()
        var adjustments: [LifeBlockAdjustment] = []
        var nextBatches = storedNextBatches
        var applied = lastAppliedAt
        var didMutateStorage = false
        
        for aspect in mentalHealthVM.lifeAspects {
            if let appliedAt = applied[aspect.id],
               now.timeIntervalSince(appliedAt) < COOLDOWN_HOURS * 3600 {
                continue
            }
            
            if var batch = nextBatches[aspect.id], now >= batch.availableAt {
                nextBatches.removeValue(forKey: aspect.id)
                applied.removeValue(forKey: aspect.id)
                didMutateStorage = true
                let adjustment = LifeBlockAdjustment(
                    aspectId: aspect.id,
                    aspectTitle: aspect.title,
                    category: aspect.category,
                    currentScore: aspect.score,
                    suggestedScore: batch.suggestedScore,
                    whyThisChange: batch.whyThisChange,
                    actionSteps: batch.actionSteps
                )
                adjustments.append(adjustment)
                continue
            }
            
            if nextBatches[aspect.id] != nil {
                continue
            }
            
            let steps: [String] = aspect.suggestions.isEmpty
                ? generateActionSteps(for: aspect)
                : Array(aspect.suggestions.prefix(5)).map(\.text)
            let suggestedImprovement = min(aspect.score + 2.0, 10.0)
            
            let whyText = generateWhyThisChange(for: aspect)
            
            let adjustment = LifeBlockAdjustment(
                aspectId: aspect.id,
                aspectTitle: aspect.title,
                category: aspect.category,
                currentScore: aspect.score,
                suggestedScore: suggestedImprovement,
                whyThisChange: whyText,
                actionSteps: steps
            )
            adjustments.append(adjustment)
        }
        
        if didMutateStorage {
            storedNextBatches = nextBatches
            lastAppliedAt = applied
        }
        
        lifeBlockAdjustments = adjustments.sorted { $0.currentScore < $1.currentScore }
    }
    
    private func generateWhyThisChange(for aspect: LifeAspect) -> String {
        if let analysis = mentalHealthVM.currentAnalysis,
           let map = analysis.whyChangesByCategory,
           let text = map[aspect.category.rawValue],
           !text.isEmpty {
            return text
        }
        
        if isSwedish {
            switch aspect.category {
            case .socialInteraction: return "Att stärka sociala kontakter genom små, regelbundna kontakter kan förbättra välmåendet. Kvalitet betyder mer än kvantitet i relationer."
            case .hobbiesActivities: return "Hobbys ger en avlastning från stress och kan förbättra humöret. Korta, hanterbara tillfällen kan vara både meningsfulla och återhämtande."
            case .routine: return "En tydligare rutin kan minska ångest genom att skapa struktur och förutsägbarhet. Små vanor bygger över tid."
            case .healthNutrition: return "Genom att förenkla kosten och stegvis lägga till nyttig mat blir det mindre press. Små förändringar känns mer hanterbara."
            case .education: return "Att lägga tid på lärande stärker självkänslan och ger känsla av framsteg. Även 10–15 minuter per dag gör skillnad."
            case .physicalActivity: return "Lite rörelse varje dag kan höja humör och energi. Det viktiga är regelbundenhet, inte intensitet."
            case .creativeOutlet: return "Kreativt uttryck ger en hälsosam avlastning för känslor. Korta kreativa tillfällen kan vara lugnande."
            case .basicSelfCare: return "Egenvård är inte egoistiskt – det behövs. Små dagliga vanor kan förebygga utmattning och ge mer ork till allt annat."
            case .futurePlanning: return "Små, uppnåeliga mål ger riktning och motivation. Något att arbeta mot ger hopp och struktur."
            case .livingSpace: return "Små förbättringar i hemmet påverkar ofta mental klarhet och stress mer än man tror. En städad och trygg miljö underlättar."
            }
        }
        
        switch aspect.category {
        case .socialInteraction:
            return "Strengthening social connections through small interactions can significantly boost mental wellbeing. Quality matters more than quantity in relationships."
        case .hobbiesActivities:
            return "Engaging in hobbies can provide an outlet for stress and improve your mood. Small, manageable sessions can be both fulfilling and restorative."
        case .routine:
            return "Establishing a consistent routine can reduce anxiety by creating structure and predictability in your day. Small, regular habits compound over time."
        case .healthNutrition:
            return "By simplifying your diet and gradually introducing healthy options, you can reduce the pressure you feel around nutrition. Small changes will make the task feel less overwhelming."
        case .education:
            return "Dedicating time to learning can boost self-esteem and provide a sense of progress. Even 10-15 minutes daily can make a significant difference."
        case .physicalActivity:
            return "Starting with small amounts of physical activity can boost mood and energy levels. The key is consistency, not intensity."
        case .creativeOutlet:
            return "Creative expression provides a healthy outlet for emotions. Even brief creative sessions can be therapeutic and stress-relieving."
        case .basicSelfCare:
            return "Prioritizing basic self-care isn't selfish—it's necessary. Small daily acts of self-care can prevent burnout and improve your capacity in all areas."
        case .futurePlanning:
            return "Setting small, achievable goals can boost your confidence and sense of direction. Having something to work toward provides motivation and hope."
        case .livingSpace:
            return "Small improvements to your physical space can have surprisingly large impacts on mental clarity and stress levels. A tidy, comfortable environment supports better functioning."
        }
    }
    
    private func colorFromName(_ name: String) -> Color {
        switch name.lowercased() {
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
    
    private static let validTipIcons: Set<String> = [
        "brain.head.profile", "brain", "person.2.fill", "figure.walk", "clock.fill", "clock",
        "leaf.fill", "lightbulb.fill", "lightbulb", "heart.circle.fill", "calendar",
        "house.fill", "wand.and.stars", "paintpalette.fill", "book.fill", "heart.fill",
        "moon.zzz.fill", "water.waves", "cloud.rain.fill", "flame.fill", "wind", "drop.fill"
    ]
    
    private func validatedIcon(_ icon: String, title: String) -> String {
        let trimmed = icon.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return "lightbulb.fill" }
        if Self.validTipIcons.contains(trimmed) { return trimmed }
        let lower = title.lowercased()
        if lower.contains("rutin") || lower.contains("routine") || lower.contains("reminder") {
            return "clock.fill"
        }
        return "lightbulb.fill"
    }
    
    private func defaultActionableTips() -> [ActionableTip] {
        if isSwedish {
            return [
                ActionableTip(title: "Daglig mindfulness", description: "Sätt av 5–10 minuter om dagen till andning eller meditation. Det kan lugna ner, särskilt i stressiga stunder, och stödja din mentala hälsa.", icon: "brain.head.profile", color: .purple),
                ActionableTip(title: "Kontakta någon ofta", description: "Försök höra av dig till minst en person varannan eller var tredje dag, via meddelande eller samtal. Små kontakter stärker humöret och nätverket utan att kännas för krävande.", icon: "person.2.fill", color: .blue),
                ActionableTip(title: "Börja röra på dig lite", description: "Lägg in bara 10 minuters lätt rörelse per dag, till exempel promenad eller stretching. Det kan påverka humör och energi mer än man tror.", icon: "figure.walk", color: .green),
                ActionableTip(title: "Påminnelser för rutiner", description: "Använd påminnelser i mobilen för enkel egenvård som vatten, måltider och hygien. Dela upp i små steg så det känns hanterbart.", icon: "clock.fill", color: .orange),
                ActionableTip(title: "Planera en nyttig måltid", description: "Istället för att ändra allt på en gång, planera en nyttig måltid per vecka. Bygg gradvis in enkla, nyttiga val i vardagen.", icon: "leaf.fill", color: .mint),
                ActionableTip(title: "Kreativ paus", description: "Lägg in 10–15 minuter per vecka på något kreativt – rita, skriv eller lyssna på musik. Låt det vara avslappnat och utan prestationskrav.", icon: "lightbulb.fill", color: .pink)
            ]
        }
        return [
            ActionableTip(
                title: "Daily Mindfulness Practice",
                description: "Consider setting aside 5-10 minutes daily for mindfulness exercises, like breathing or meditation. This can calm you, especially during high-stress moments, enhancing your overall mental health.",
                icon: "brain.head.profile",
                color: .purple
            ),
            ActionableTip(
                title: "Reach Out Often",
                description: "Try to connect with at least one person every few days, whether it's through a text or a call. Small interactions can boost your mood and help nurture your social support network without feeling too demanding.",
                icon: "person.2.fill",
                color: .blue
            ),
            ActionableTip(
                title: "Gradual Exercise Start",
                description: "Aim to incorporate just 10 minutes of light physical activity into your day, such as a walk or stretching. This small step can significantly impact your mood and overall energy levels.",
                icon: "figure.walk",
                color: .green
            ),
            ActionableTip(
                title: "Set Routine Reminders",
                description: "Use reminders on your phone to establish basic self-care routines like hydration, meals, and hygiene. Breaking down these tasks into manageable chunks can help maintain a consistent routine without overwhelming you.",
                icon: "clock.fill",
                color: .orange
            ),
            ActionableTip(
                title: "Nutrition Planning",
                description: "Instead of overhauling your diet, try to plan one healthy meal each week. Gradually incorporate simple, nutritious foods into your routine, making the changes less overwhelming and more sustainable.",
                icon: "leaf.fill",
                color: .mint
            ),
            ActionableTip(
                title: "Creative Recovery Time",
                description: "Dedicate a short, unplanned 10-15 minute slot each week for a creative activity. This could be anything you find interesting or useful, whether it's drawing, writing, or playing music, letting it be a joyful escape.",
                icon: "lightbulb.fill",
                color: .pink
            )
        ]
    }
    
    private func generateActionSteps(for aspect: LifeAspect) -> [String] {
        switch aspect.category {
        case .socialInteraction:
            return [
                "Reach out to one friend or family member daily",
                "Join an online community or local group",
                "Schedule regular social check-ins"
            ]
        case .hobbiesActivities:
            return [
                "Dedicate 15 minutes daily to a hobby",
                "Try one new activity this week",
                "Set aside time without pressure or goals"
            ]
        case .routine:
            return [
                "Set a consistent wake-up and bedtime",
                "Create a morning routine checklist",
                "Schedule meal times at regular intervals"
            ]
        case .healthNutrition:
            return [
                "Plan one healthy meal this week",
                "Keep healthy snacks accessible",
                "Drink water at regular intervals"
            ]
        case .education:
            return [
                "Read for 10-15 minutes daily",
                "Take an online course on a topic of interest",
                "Listen to educational podcasts"
            ]
        case .physicalActivity:
            return [
                "Take a 10-minute walk daily",
                "Try gentle stretching in the morning",
                "Set achievable weekly activity goals"
            ]
        case .creativeOutlet:
            return [
                "Spend 15 minutes on a creative project",
                "Try journaling or drawing",
                "Explore a new creative medium"
            ]
        case .basicSelfCare:
            return [
                "Set daily reminders for hygiene tasks",
                "Create a bedtime routine",
                "Prepare simple, regular meals"
            ]
        case .futurePlanning:
            return [
                "Write down one short-term goal",
                "Break long-term goals into small steps",
                "Review and adjust goals weekly"
            ]
        case .livingSpace:
            return [
                "Declutter one area of your space",
                "Add plants or improve lighting",
                "Organize one room at a time"
            ]
        }
    }
    
    func applyAdjustment(_ adjustment: LifeBlockAdjustment) {
        mentalHealthVM.updateAspectScore(aspectId: adjustment.aspectId, newScore: adjustment.suggestedScore)
        
        var applied = lastAppliedAt
        applied[adjustment.aspectId] = Date()
        lastAppliedAt = applied
        
        Task {
            await requestAndStoreNextBatch(aspectId: adjustment.aspectId, currentScore: adjustment.suggestedScore, category: adjustment.category)
        }
        
        generateLifeBlockAdjustments()
        saveAppliedAdjustments()
        NotificationCenter.default.post(name: .aiCoachContextDidChange, object: nil)
    }
    
    private func requestAndStoreNextBatch(aspectId: UUID, currentScore: Double, category: LifeAspect.Category) async {
        guard let result = await mentalHealthVM.requestNextSuggestionsBatch(aspectId: aspectId) else { return }
        let availableAt = Date().addingTimeInterval(COOLDOWN_HOURS * 3600)
        let batch = NextSuggestionsBatch(
            actionSteps: result.steps,
            whyThisChange: result.whyThisChange,
            suggestedScore: result.suggestedScore,
            availableAt: availableAt
        )
        var batches = storedNextBatches
        batches[aspectId] = batch
        storedNextBatches = batches
    }
    
    private func saveAppliedAdjustments() {
        let appliedIds = lifeBlockAdjustments.filter { $0.isApplied }.map { $0.id.uuidString }
        UserDefaults.standard.set(appliedIds, forKey: appliedStorageKey)
    }
    
    private func loadAppliedAdjustments() {
        guard let appliedIds = UserDefaults.standard.stringArray(forKey: appliedStorageKey) else { return }
        
        for idString in appliedIds {
            if let uuid = UUID(uuidString: idString),
               let index = lifeBlockAdjustments.firstIndex(where: { $0.id == uuid }) {
                lifeBlockAdjustments[index].isApplied = true
            }
        }
    }
    
    func refresh() {
        generateInsights()
        loadAppliedAdjustments()
    }
}


