import Foundation
import SwiftUI

@MainActor
final class CalendarViewModel: ObservableObject {
    @Published var events: [CalendarEvent] = []
    @Published var showingAddEvent: Bool = false
    
    private let storageKey = "calendar_events"
    
    init() {
        loadEvents()
    }
    
    func addEvent(_ event: CalendarEvent) {
        print("📝 CalendarViewModel.addEvent called")
        print("   Event ID: \(event.id)")
        print("   Title: \(event.title)")
        print("   Events before: \(events.count)")
        events.append(event)
        sortEvents()
        print("   Events after: \(events.count)")
        saveEvents()
        print("   ✓ Event saved")
    }
    
    func deleteEvent(at offsets: IndexSet) {
        events.remove(atOffsets: offsets)
        saveEvents()
    }
    
    func deleteEvent(eventId: UUID) {
        events.removeAll { $0.id == eventId }
        saveEvents()
    }
    
    func upcomingEvents(limit: Int = 3) -> [CalendarEvent] {
        let now = Date()
        let upcoming = events
            .filter { event in
                // Event is upcoming if it hasn't finished yet
                if let endDate = event.endDate {
                    return endDate > now
                } else {
                    // For events without end time, show if start time is in the future
                    return event.startDate > now
                }
            }
            .sorted { $0.startDate < $1.startDate }
        
        return Array(upcoming.prefix(limit))
    }
    
    func eventsForToday() -> [CalendarEvent] {
        events.filter { $0.isToday }
            .sorted { $0.startDate < $1.startDate }
    }
    
    func upcomingEventsExcludingToday() -> [CalendarEvent] {
        events.filter { $0.isUpcoming && !$0.isToday }
            .sorted { $0.startDate < $1.startDate }
    }
    
    func pastEvents() -> [CalendarEvent] {
        events.filter { $0.isPast }
            .sorted { $0.startDate > $1.startDate }
    }
    
    func events(for date: Date) -> [CalendarEvent] {
        let calendar = Calendar.current
        return events.filter { event in
            calendar.isDate(event.startDate, inSameDayAs: date)
        }.sorted { $0.startDate < $1.startDate }
    }
    
    private func sortEvents() {
        events.sort { $0.startDate < $1.startDate }
    }
    
    private func saveEvents() {
        if let encoded = try? JSONEncoder().encode(events) {
            UserDefaults.standard.set(encoded, forKey: storageKey)
        }
    }
    
    private func loadEvents() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([CalendarEvent].self, from: data) else {
            return
        }
        
        events = decoded
        sortEvents()
    }
}


