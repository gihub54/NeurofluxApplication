import Foundation
import SwiftUI

@MainActor
final class DailyJournalViewModel: ObservableObject {
    @Published var entries: [DailyEntry] = []
    @Published var newMoodScore: Double = 5.0
    @Published var newComment: String = ""
    @Published var showingAddEntry: Bool = false
    
    private let storageKey = "daily_journal_entries"
    
    init() {
        loadEntries()
    }
    
    func addEntry() {
        let trimmedComment = newComment.trimmingCharacters(in: .whitespacesAndNewlines)
        let entry = DailyEntry(
            moodScore: newMoodScore,
            comment: newComment
        )
        
        entries.insert(entry, at: 0)
        saveEntries()
        
        if !trimmedComment.isEmpty {
            NotificationCenter.default.post(name: .aiCoachContextDidChange, object: nil)
        }
        
        newMoodScore = 5.0
        newComment = ""
        showingAddEntry = false
    }
    
    func updateEntry(_ entry: DailyEntry) {
        if let index = entries.firstIndex(where: { $0.id == entry.id }) {
            entries[index] = entry
            saveEntries()
            if !entry.comment.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                NotificationCenter.default.post(name: .aiCoachContextDidChange, object: nil)
            }
        }
    }
    
    func deleteEntry(at offsets: IndexSet) {
        entries.remove(atOffsets: offsets)
        saveEntries()
    }
    
    func deleteEntry(_ entry: DailyEntry) {
        entries.removeAll { $0.id == entry.id }
        saveEntries()
    }
    
    func getEntriesForDate(_ date: Date) -> [DailyEntry] {
        let calendar = Calendar.current
        return entries.filter { entry in
            calendar.isDate(entry.date, inSameDayAs: date)
        }
    }
    
    func getAverageMood(for days: Int = 7) -> Double {
        let calendar = Calendar.current
        let startDate = calendar.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        
        let recentEntries = entries.filter { $0.date >= startDate }
        
        guard !recentEntries.isEmpty else { return 5.0 }
        
        let sum = recentEntries.reduce(0.0) { $0 + $1.moodScore }
        return sum / Double(recentEntries.count)
    }
    
    func getMoodTrend() -> MoodTrend {
        guard entries.count >= 2 else { return .stable }
        
        let recentAverage = getAverageMood(for: 3)
        let olderAverage = getAverageMood(for: 7)
        
        let difference = recentAverage - olderAverage
        
        if difference > 1.0 {
            return .improving
        } else if difference < -1.0 {
            return .declining
        } else {
            return .stable
        }
    }
    
    enum MoodTrend {
        case improving
        case stable
        case declining
        
        var description: String {
            switch self {
            case .improving: return "Improving"
            case .stable: return "Stable"
            case .declining: return "Declining"
            }
        }
        
        var icon: String {
            switch self {
            case .improving: return "arrow.up.circle.fill"
            case .stable: return "arrow.forward.circle.fill"
            case .declining: return "arrow.down.circle.fill"
            }
        }
        
        var color: String {
            switch self {
            case .improving: return "green"
            case .stable: return "blue"
            case .declining: return "orange"
            }
        }
    }
    
    private func saveEntries() {
        if let encoded = try? JSONEncoder().encode(entries) {
            UserDefaults.standard.set(encoded, forKey: storageKey)
        }
    }
    
    private func loadEntries() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([DailyEntry].self, from: data) else {
            return
        }
        
        entries = decoded.sorted { $0.date > $1.date }
    }
}

