import SwiftUI

struct CalendarAddDateItem: Identifiable {
    let id = UUID()
    let date: Date
}

struct CalendarView: View {
    @ObservedObject var viewModel: CalendarViewModel
    @Binding var initialDate: Date?
    var showsCloseButton: Bool = true
    var onOpenMoreMenu: (() -> Void)?
    @State private var selectedDate: Date?
    @State private var addEventForDate: CalendarAddDateItem?
    @State private var editingEvent: CalendarEvent?
    @Environment(\.showingCalendar) private var showingCalendar
    @Environment(\.appTheme) private var theme
    
    private var screenBackground: Color {
        theme.backgroundColor ?? Color(uiColor: .systemBackground)
    }
    
    init(viewModel: CalendarViewModel? = nil, initialDate: Binding<Date?> = .constant(nil), showsCloseButton: Bool = true, onOpenMoreMenu: (() -> Void)? = nil) {
        if let vm = viewModel {
            self.viewModel = vm
        } else {
            self.viewModel = CalendarViewModel()
        }
        self._initialDate = initialDate
        self.showsCloseButton = showsCloseButton
        self.onOpenMoreMenu = onOpenMoreMenu
    }
    
    var body: some View {
        Group {
            if let selectedDate = selectedDate {
                WeekDetailView(
                    viewModel: viewModel,
                    selectedDate: selectedDate,
                    onBack: { self.selectedDate = nil },
                    onAddEvent: { date in
                        addEventForDate = CalendarAddDateItem(date: date)
                    },
                    onEditEvent: { event in
                        editingEvent = event
                    }
                )
            } else {
                MonthGridView(
                    viewModel: viewModel,
                    onDateSelected: { date in
                        selectedDate = date
                    }
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(screenBackground)
        .tint(theme.accentColor ?? .blue)
        .navigationTitle(selectedDate == nil ? L10n.calendar() : "")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if let date = initialDate {
                selectedDate = date
                initialDate = nil
            }
        }
        .toolbar {
            if showsCloseButton {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(L10n.close()) {
                        withAnimation {
                            showingCalendar.wrappedValue = false
                        }
                    }
                }
            }
            if let onOpenMoreMenu {
                ToolbarItem(placement: .navigationBarTrailing) {
                    MoreMenuButton(action: onOpenMoreMenu)
                }
            }
        }
        .sheet(item: $addEventForDate) { item in
            AddEventView(viewModel: viewModel, preselectedDate: item.date)
        }
        .sheet(item: $editingEvent) { event in
            AddEventView(viewModel: viewModel, editingEvent: event)
        }
    }
}

// MARK: - Month Grid View
struct MonthGridView: View {
    @ObservedObject var viewModel: CalendarViewModel
    let onDateSelected: (Date) -> Void
    @Environment(\.appTheme) private var theme

    @State private var displayedMonths: [Date] = []
    @State private var didScrollToCurrentMonth = false

    private let calendar = Calendar.current

    private var gridBackground: Color {
        theme.backgroundColor ?? Color(uiColor: .systemGroupedBackground)
    }

    private var currentMonthStart: Date {
        calendar.date(from: calendar.dateComponents([.year, .month], from: Date())) ?? Date()
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 32) {
                    ForEach(displayedMonths, id: \.self) { monthStart in
                        MonthView(
                            monthStart: monthStart,
                            viewModel: viewModel,
                            onDateSelected: onDateSelected
                        )
                        .id(monthStart)
                    }
                }
                .padding()
            }
            .background(gridBackground)
            .scrollContentBackground(.hidden)
            .tabScreenContent(background: gridBackground)
            .onAppear {
                generateMonths()
            }
            .onChange(of: displayedMonths.count) { _, count in
                guard count > 0, !didScrollToCurrentMonth else { return }
                didScrollToCurrentMonth = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                    withAnimation(.easeOut(duration: 0.2)) {
                        proxy.scrollTo(currentMonthStart, anchor: .top)
                    }
                }
            }
        }
    }

    private func generateMonths() {
        let today = Date()
        guard let anchorMonth = calendar.date(
            from: calendar.dateComponents([.year, .month], from: calendar.date(byAdding: .month, value: -6, to: today)!)
        ) else { return }

        var months: [Date] = []
        for offset in 0..<30 {
            if let month = calendar.date(byAdding: .month, value: offset, to: anchorMonth),
               let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: month)) {
                months.append(monthStart)
            }
        }

        displayedMonths = months
    }
}

// MARK: - Single Month View
struct MonthView: View {
    let monthStart: Date
    @ObservedObject var viewModel: CalendarViewModel
    let onDateSelected: (Date) -> Void
    @Environment(\.appTheme) private var theme
    
    private let calendar = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible()), count: 7)
    
    var body: some View {
        VStack(spacing: 12) {
            Text(monthYearString)
                .font(.title2)
                .fontWeight(.bold)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(weekdaySymbols, id: \.self) { symbol in
                    Text(symbol)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
                
                ForEach(daysInMonth, id: \.self) { date in
                    if let date = date {
                        DayCell(
                            date: date,
                            events: viewModel.events(for: date),
                            isToday: calendar.isDateInToday(date),
                            onTap: { onDateSelected(date) }
                        )
                    } else {
                        Color.clear
                            .frame(height: 50)
                    }
                }
            }
        }
        .padding()
        .background(theme.sectionBackgroundColor ?? theme.cardBackgroundColor ?? Color.gray.opacity(0.06))
        .cornerRadius(16)
    }
    
    private var monthYearString: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: AppLanguage.current == .sv ? "sv_SE" : "en_US")
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: monthStart)
    }
    
    private var weekdaySymbols: [String] {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: AppLanguage.current == .sv ? "sv_SE" : "en_US")
        guard let s = formatter.shortWeekdaySymbols, s.count >= 7 else {
            return ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
        }
        return [s[1], s[2], s[3], s[4], s[5], s[6], s[0]]
    }
    
    private var daysInMonth: [Date?] {
        var days: [Date?] = []
        
        guard let monthInterval = calendar.dateInterval(of: .month, for: monthStart) else {
            return days
        }
        
        let firstDayOfMonth = monthInterval.start
        let lastDayOfMonth = calendar.date(byAdding: DateComponents(day: -1), to: monthInterval.end)!
        
        let firstWeekday = calendar.component(.weekday, from: firstDayOfMonth)
        var startOffset = firstWeekday - calendar.firstWeekday
        
        if startOffset < 0 {
            startOffset += 7
        }
        
        for _ in 0..<startOffset {
            days.append(nil)
        }
        
        var currentDate = firstDayOfMonth
        while currentDate <= lastDayOfMonth {
            days.append(currentDate)
            currentDate = calendar.date(byAdding: .day, value: 1, to: currentDate)!
        }
        
        return days
    }
}

// MARK: - Day Cell
struct DayCell: View {
    let date: Date
    let events: [CalendarEvent]
    let isToday: Bool
    let onTap: () -> Void
    @Environment(\.appTheme) private var theme
    
    private let calendar = Calendar.current
    
    private var accentColor: Color {
        theme.accentColor ?? .blue
    }
    
    private let dotRowHeight: CGFloat = 12
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 4) {
                Text("\(calendar.component(.day, from: date))")
                    .font(.body)
                    .fontWeight(isToday ? .bold : .regular)
                    .foregroundColor(isToday ? .white : .primary)
                
                ZStack {
                    if !events.isEmpty {
                        HStack(spacing: 2) {
                            ForEach(0..<min(events.count, 3), id: \.self) { index in
                                Circle()
                                    .fill(eventColor(for: events[index]))
                                    .frame(width: 4, height: 4)
                            }
                        }
                    }
                }
                .frame(height: dotRowHeight)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(isToday ? accentColor : Color.clear)
            .cornerRadius(8)
        }
        .buttonStyle(.plain)
    }
    
    private func eventColor(for event: CalendarEvent) -> Color {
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
}

// MARK: - Week Detail View
struct WeekDetailView: View {
    @ObservedObject var viewModel: CalendarViewModel
    @State var selectedDate: Date
    let onBack: () -> Void
    let onAddEvent: (Date) -> Void
    let onEditEvent: (CalendarEvent) -> Void
    @Environment(\.appTheme) private var theme
    
    @State private var weekStart: Date
    @State private var scrollPosition: CGFloat = 0
    @GestureState private var dragOffset: CGFloat = 0
    @State private var currentScrollOffset: CGFloat = 0
    @State private var showMoreEventsButton = false
    @State private var nextEventBelow: CalendarEvent?
    @State private var scrollProxy: ScrollViewProxy?
    
    private let calendar = Calendar.current
    private let hourHeight: CGFloat = 60.0
    
    init(viewModel: CalendarViewModel, selectedDate: Date, onBack: @escaping () -> Void, onAddEvent: @escaping (Date) -> Void, onEditEvent: @escaping (CalendarEvent) -> Void) {
        self.viewModel = viewModel
        self._selectedDate = State(initialValue: selectedDate)
        self.onBack = onBack
        self.onAddEvent = onAddEvent
        self.onEditEvent = onEditEvent
        
        let calendar = Calendar.current
        var components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: selectedDate)
        components.hour = 0
        components.minute = 0
        components.second = 0
        let weekStart = calendar.date(from: components) ?? selectedDate
        self._weekStart = State(initialValue: weekStart)
    }
    
    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                headerView
                
                weekHeaderView
                
                ScrollViewReader { proxy in
                    ScrollView {
                        GeometryReader { geometry in
                            let offset = geometry.frame(in: .named("scroll")).minY
                            Color.clear
                                .preference(key: ScrollOffsetPreferenceKey.self, value: offset)
                                .onChange(of: offset) { oldValue, newValue in
                                    currentScrollOffset = newValue
                                    checkIfEventsBelow()
                                }
                        }
                        .frame(height: 0)
                        
                        timelineView
                            .id("timeline")
                            .background(
                                GeometryReader { geo in
                                    Color.clear
                                        .onChange(of: geo.frame(in: .named("scroll")).minY) { oldValue, newValue in
                                            // Continuous tracking as backup
                                            currentScrollOffset = newValue
                                            checkIfEventsBelow()
                                        }
                                }
                            )
                    }
                    .background(sectionBackground)
                    .coordinateSpace(name: "scroll")
                    .onAppear {
                        scrollProxy = proxy
                        scrollToStartHour(proxy: proxy)
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            checkIfEventsBelow()
                        }
                    }
                    .onChange(of: weekStart) { _, _ in
                        // Small delay to ensure daysInWeek is updated
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            scrollToStartHour(proxy: proxy)
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                            checkIfEventsBelow()
                        }
                    }
                    .onChange(of: viewModel.events.count) { _, _ in
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            checkIfEventsBelow()
                        }
                    }
                }
            }
            .gesture(
                DragGesture(minimumDistance: 50)
                    .onEnded { gesture in
                        if gesture.translation.width < -50 {
                            moveToNextWeek()
                        } else if gesture.translation.width > 50 {
                            moveToPreviousWeek()
                        }
                    }
            )
            
            // Button - scrolls to next event below view
            if showMoreEventsButton, let nextEvent = nextEventBelow {
                let accent = theme.accentColor ?? .blue
                Button(action: {
                    scrollToNextEvent(nextEvent)
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.down")
                            .font(.caption2)
                        Text(L10n.moreEventsBelow())
                            .font(.caption2)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(accent.opacity(0.9))
                    .foregroundColor(.white)
                    .cornerRadius(16)
                }
                .buttonStyle(.plain)
                .padding(.bottom, 8)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }
    
    private var accentColor: Color {
        theme.accentColor ?? .blue
    }
    
    private var sectionBackground: Color {
        theme.sectionBackgroundColor ?? theme.backgroundColor ?? Color.gray.opacity(0.06)
    }
    
    private var headerBackground: Color {
        theme.backgroundColor ?? Color.gray.opacity(0.12)
    }
    
    private var cardBackground: Color {
        theme.cardBackgroundColor ?? Color.gray.opacity(0.08)
    }
    
    private var headerView: some View {
        HStack {
            Button(action: onBack) {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                    Text("Calendar")
                }
                .foregroundColor(accentColor)
            }
            
            Spacer()
            
            Text(weekRangeString)
                .font(.headline)
            
            Spacer()
            
            Button(action: {
                var components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date())
                components.hour = 0
                components.minute = 0
                components.second = 0
                weekStart = calendar.date(from: components) ?? Date()
            }) {
                Text(L10n.today())
                    .font(.subheadline)
                    .foregroundColor(accentColor)
            }
        }
        .padding()
        .background(headerBackground)
        .tint(accentColor)
    }
    
    private var weekHeaderView: some View {
        HStack(spacing: 0) {
            Spacer()
                .frame(width: 50)
            
            ForEach(daysInWeek, id: \.self) { date in
                VStack(spacing: 4) {
                    Text(dayName(for: date))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    Text("\(calendar.component(.day, from: date))")
                        .font(.body)
                        .fontWeight(calendar.isDateInToday(date) ? .bold : .regular)
                        .foregroundColor(calendar.isDateInToday(date) ? .white : .primary)
                        .frame(width: 32, height: 32)
                        .background(calendar.isDateInToday(date) ? accentColor : Color.clear)
                        .clipShape(Circle())
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 12)
        .background(headerBackground)
    }
    
    private var timelineView: some View {
        HStack(alignment: .top, spacing: 0) {
            timeLabelsColumn
            
            HStack(spacing: 0) {
                ForEach(daysInWeek, id: \.self) { date in
                    DayColumnView(
                        date: date,
                        events: viewModel.events(for: date),
                        onAddEvent: { dateWithTime in
                            onAddEvent(dateWithTime)
                        },
                        onEditEvent: onEditEvent
                    )
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .background(sectionBackground)
    }
    
    private var timeLabelsColumn: some View {
        VStack(spacing: 0) {
            ForEach(0..<24, id: \.self) { hour in
                Text(timeString(for: hour))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 50, height: 60, alignment: .top)
                    .id("hour_\(hour)")
            }
        }
    }
    
    private var daysInWeek: [Date] {
        let days = (0..<7).compactMap { offset -> Date? in
            guard let day = calendar.date(byAdding: .day, value: offset, to: weekStart) else {
                return nil
            }
            // Ensure each day starts at midnight
            var components = calendar.dateComponents([.year, .month, .day], from: day)
            components.hour = 0
            components.minute = 0
            components.second = 0
            components.timeZone = calendar.timeZone
            
            let normalized = calendar.date(from: components)
            
            #if DEBUG
            if offset == 0 {
                let formatter = DateFormatter()
                formatter.dateStyle = .medium
                print("📅 Week starting: \(formatter.string(from: weekStart))")
                print("   First day normalized: \(normalized.map { formatter.string(from: $0) } ?? "nil")")
            }
            #endif
            
            return normalized
        }
        return days
    }
    
    private var weekRangeString: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: AppLanguage.current == .sv ? "sv_SE" : "en_US")
        formatter.dateFormat = "MMM d"
        
        guard let weekEnd = calendar.date(byAdding: .day, value: 6, to: weekStart) else {
            return ""
        }
        
        let startString = formatter.string(from: weekStart)
        let endString = formatter.string(from: weekEnd)
        
        return "\(startString) - \(endString)"
    }
    
    private func dayName(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: AppLanguage.current == .sv ? "sv_SE" : "en_US")
        formatter.dateFormat = "EEE"
        return formatter.string(from: date)
    }
    
    private func timeString(for hour: Int) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: AppLanguage.current == .sv ? "sv_SE" : "en_US")
        formatter.dateFormat = "HH:mm"
        
        var components = calendar.dateComponents([.year, .month, .day], from: Date())
        components.hour = hour
        components.minute = 0
        
        guard let date = calendar.date(from: components) else { return "" }
        return formatter.string(from: date)
    }
    
    private func moveToNextWeek() {
        if let nextWeek = calendar.date(byAdding: .weekOfYear, value: 1, to: weekStart) {
            withAnimation {
                weekStart = nextWeek
            }
        }
    }
    
    private func moveToPreviousWeek() {
        if let previousWeek = calendar.date(byAdding: .weekOfYear, value: -1, to: weekStart) {
            withAnimation {
                weekStart = previousWeek
            }
        }
    }
    
    private func calculateStartHour() -> Int {
        let eventsThisWeek = daysInWeek.flatMap { viewModel.events(for: $0) }
        
        print("\n🕐 Calculating start hour for week")
        print("   Found \(eventsThisWeek.count) events this week")
        
        // Find the EARLIEST HOUR (time of day) among all events in the week
        // regardless of which day they're on
        if !eventsThisWeek.isEmpty {
            let hours = eventsThisWeek.map { calendar.component(.hour, from: $0.startDate) }
            if let earliestHour = hours.min() {
                print("   Earliest hour in week: \(earliestHour):00")
                if earliestHour < 6 {
                    print("   ✓ Scrolling to hour \(earliestHour)")
                    return earliestHour
                }
            }
        }
        
        print("   ✓ Scrolling to default hour 6")
        return 6
    }
    
    private func scrollToStartHour(proxy: ScrollViewProxy) {
        let targetHour = calculateStartHour()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            withAnimation {
                proxy.scrollTo("hour_\(targetHour)", anchor: .top)
            }
        }
    }
    
    private func scrollToNextEvent(_ event: CalendarEvent) {
        guard let proxy = scrollProxy else { return }
        
        let eventHour = calendar.component(.hour, from: event.startDate)
        
        // For late events (after 8 PM), anchor to bottom so we can see it
        // Otherwise, center it on screen
        let anchor: UnitPoint = eventHour >= 20 ? .bottom : .center
        
        withAnimation(.easeInOut(duration: 0.4)) {
            proxy.scrollTo("hour_\(eventHour)", anchor: anchor)
        }
        
        // Re-check after scroll completes
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            checkIfEventsBelow()
        }
    }
    
    // Check if there are any events below the visible area
    private func checkIfEventsBelow() {
        let eventsThisWeek = daysInWeek.flatMap { viewModel.events(for: $0) }
        let scrolledDistance = abs(currentScrollOffset)
        let screenHeight = UIScreen.main.bounds.height
        let headerHeight: CGFloat = 150
        let bottomBarHeight: CGFloat = 120
        let viewportHeight = screenHeight - headerHeight - bottomBarHeight
        let visibleBottom = scrolledDistance + viewportHeight
        
        // Find all events below visible area
        let buffer: CGFloat = 30
        var eventsBelow: [CalendarEvent] = []
        
        for event in eventsThisWeek {
            let eventHour = calendar.component(.hour, from: event.startDate)
            let eventMinute = calendar.component(.minute, from: event.startDate)
            let eventPosition = CGFloat(eventHour * 60 + eventMinute)
            
            if eventPosition > (visibleBottom + buffer) {
                eventsBelow.append(event)
            }
        }
        
        // Sort by start time and get the next one
        eventsBelow.sort { $0.startDate < $1.startDate }
        let nextEvent = eventsBelow.first
        
        // Update button visibility
        withAnimation(.easeInOut(duration: 0.2)) {
            showMoreEventsButton = !eventsBelow.isEmpty
            nextEventBelow = nextEvent
        }
    }
}

struct ScrollOffsetPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

// MARK: - Day Column View
struct DayColumnView: View {
    let date: Date
    let events: [CalendarEvent]
    let onAddEvent: (Date) -> Void
    let onEditEvent: (CalendarEvent) -> Void
    
    private let calendar = Calendar.current
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            VStack(spacing: 0) {
                ForEach(0..<24, id: \.self) { hour in
                    Rectangle()
                        .stroke(Color.gray.opacity(0.2), lineWidth: 0.5)
                        .frame(height: 60)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            let tappedDate = createDate(hour: hour)
                            onAddEvent(tappedDate)
                        }
                }
            }
            
            ForEach(events) { event in
                EventBlockView(event: event, date: date, onTap: {
                    onEditEvent(event)
                })
                .id(event.id)  // Force refresh when events change
            }
        }
    }
    
    private func createDate(hour: Int) -> Date {
        var components = calendar.dateComponents([.year, .month, .day], from: date)
        components.hour = hour
        components.minute = 0
        components.second = 0
        components.timeZone = calendar.timeZone
        
        let created = calendar.date(from: components) ?? date
        
        #if DEBUG
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        print("🗓️ createDate called:")
        print("   Input date: \(formatter.string(from: date))")
        print("   Hour: \(hour)")
        print("   Created: \(formatter.string(from: created))")
        #endif
        
        return created
    }
}

// MARK: - Event Block View
struct EventBlockView: View {
    let event: CalendarEvent
    let date: Date
    let onTap: () -> Void
    
    private let calendar = Calendar.current
    
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(event.title)
                .font(.caption)
                .fontWeight(.semibold)
                .lineLimit(1)
            
            Text(timeString)
                .font(.caption2)
        }
        .foregroundColor(.white)
        .padding(4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: blockHeight)
        .background(eventColor.opacity(0.8))
        .cornerRadius(4)
        .padding(.horizontal, 2)
        .contentShape(Rectangle())  // Make entire area tappable
        .onTapGesture {
            onTap()
        }
        .offset(y: topOffset)
        .zIndex(10)  // Events should be on top and have priority
    }
    
    private var eventColor: Color {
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
    
    private var topOffset: CGFloat {
        let hour = calendar.component(.hour, from: event.startDate)
        let minute = calendar.component(.minute, from: event.startDate)
        
        return CGFloat(hour * 60 + minute)
    }
    
    private var blockHeight: CGFloat {
        if let duration = event.durationMinutes {
            return max(CGFloat(duration), 30)
        }
        return 30
    }
    
    private var timeString: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        
        if let endDate = event.endDate {
            return "\(formatter.string(from: event.startDate)) - \(formatter.string(from: endDate))"
        } else {
            return formatter.string(from: event.startDate)
        }
    }
}

// MARK: - Add Event View
struct AddEventView: View {
    @ObservedObject var viewModel: CalendarViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appTheme) private var theme
    
    @State private var eventId: UUID?
    @State private var title: String = ""
    @State private var description: String = ""
    @State private var eventDate: Date
    @State private var startTime: Date
    @State private var hasEndTime: Bool = true
    @State private var endTime: Date
    @State private var category: CalendarEvent.EventCategory = .unspecified
    @State private var showingDeleteAlert = false
    
    private var isEditing: Bool {
        eventId != nil
    }
    
    init(viewModel: CalendarViewModel, preselectedDate: Date? = nil, editingEvent: CalendarEvent? = nil) {
        self.viewModel = viewModel
        let calendar = Calendar.current
        
        if let event = editingEvent {
            self._eventId = State(initialValue: event.id)
            self._title = State(initialValue: event.title)
            self._description = State(initialValue: event.description)
            self._eventDate = State(initialValue: calendar.startOfDay(for: event.startDate))
            self._startTime = State(initialValue: event.startDate)
            self._hasEndTime = State(initialValue: event.hasEndTime)
            self._endTime = State(initialValue: event.endDate ?? event.startDate.addingTimeInterval(3600))
            self._category = State(initialValue: event.category)
        } else {
            let initialDate: Date
            if let preselected = preselectedDate {
                initialDate = preselected
            } else {
                let now = Date()
                var components = calendar.dateComponents([.year, .month, .day, .hour], from: now)
                components.minute = 0
                components.second = 0
                initialDate = calendar.date(from: components) ?? now
            }
            self._eventDate = State(initialValue: calendar.startOfDay(for: initialDate))
            self._startTime = State(initialValue: initialDate)
            self._endTime = State(initialValue: initialDate.addingTimeInterval(3600))
        }
    }
    
    private var formBackground: Color {
        theme.backgroundColor ?? Color(uiColor: .systemGroupedBackground)
    }
    
    private var formRowBackground: Color {
        theme.sectionBackgroundColor ?? theme.cardBackgroundColor ?? Color(uiColor: .secondarySystemGroupedBackground)
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                formBackground
                    .ignoresSafeArea()
                Form {
                Section(L10n.eventDetails()) {
                    TextField(L10n.titleField(), text: $title)
                        .listRowBackground(formRowBackground)
                    
                    TextField(L10n.descriptionOptional(), text: $description, axis: .vertical)
                        .lineLimit(3...6)
                        .listRowBackground(formRowBackground)
                    
                    Picker(L10n.category(), selection: $category) {
                        ForEach(CalendarEvent.EventCategory.allCases, id: \.self) { cat in
                            HStack {
                                if !cat.icon.isEmpty {
                                    Image(systemName: cat.icon)
                                }
                                Text(L10n.eventCategoryDisplayName(cat.rawValue))
                            }
                            .tag(cat)
                        }
                    }
                    .listRowBackground(formRowBackground)
                }
                
                Section {
                    DatePicker(L10n.eventDate(), selection: $eventDate, displayedComponents: .date)
                        .listRowBackground(formRowBackground)
                    
                    DatePicker(L10n.start(), selection: $startTime, displayedComponents: .hourAndMinute)
                        .listRowBackground(formRowBackground)
                    
                    Toggle(L10n.hasEndTime(), isOn: $hasEndTime)
                        .listRowBackground(formRowBackground)
                    
                    if hasEndTime {
                        DatePicker(L10n.end(), selection: $endTime, displayedComponents: .hourAndMinute)
                            .listRowBackground(formRowBackground)
                    }
                } header: {
                    Text(L10n.dateAndTime())
                }
                
                if isEditing {
                    Section {
                        Button(role: .destructive, action: {
                            showingDeleteAlert = true
                        }) {
                            HStack {
                                Spacer()
                                Image(systemName: "trash")
                                Text(L10n.deleteEvent())
                                Spacer()
                            }
                        }
                        .listRowBackground(formRowBackground)
                    }
                }
            }
            .scrollContentBackground(theme.backgroundColor != nil ? .hidden : .automatic)
            .tint(theme.accentColor ?? .blue)
            .navigationTitle(isEditing ? L10n.editEvent() : L10n.newEvent())
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.cancel()) {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? L10n.save() : L10n.add()) {
                        if isEditing, let id = eventId {
                            viewModel.deleteEvent(eventId: id)
                        }
                        let calendar = Calendar.current
                        let startDate = calendar.date(
                            bySettingHour: calendar.component(.hour, from: startTime),
                            minute: calendar.component(.minute, from: startTime),
                            second: 0,
                            of: eventDate
                        ) ?? eventDate
                        let finalEndDate: Date?
                        if hasEndTime {
                            let endOnSameDay = calendar.date(
                                bySettingHour: calendar.component(.hour, from: endTime),
                                minute: calendar.component(.minute, from: endTime),
                                second: 0,
                                of: eventDate
                            ) ?? startDate.addingTimeInterval(3600)
                            finalEndDate = endOnSameDay > startDate ? endOnSameDay : startDate.addingTimeInterval(3600)
                        } else {
                            finalEndDate = nil
                        }
                        let event = CalendarEvent(
                            title: title,
                            description: description,
                            startDate: startDate,
                            endDate: finalEndDate,
                            category: category
                        )
                        
                        print("   Creating event with ID: \(event.id)")
                        viewModel.addEvent(event)
                        print("   Event added to viewModel")
                        print("   Total events now: \(viewModel.events.count)")
                        
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .alert(L10n.deleteEventConfirm(), isPresented: $showingDeleteAlert) {
                Button(L10n.cancel(), role: .cancel) {}
                Button(L10n.delete(), role: .destructive) {
                    if let id = eventId {
                        viewModel.deleteEvent(eventId: id)
                        dismiss()
                    }
                }
            } message: {
                Text(L10n.deleteEventMessage())
            }
            .onChange(of: eventDate) { _, newValue in
                if hasEndTime {
                    let calendar = Calendar.current
                    let endComponents = calendar.dateComponents([.hour, .minute], from: endTime)
                    endTime = calendar.date(bySettingHour: endComponents.hour ?? 0, minute: endComponents.minute ?? 0, second: 0, of: newValue) ?? newValue.addingTimeInterval(3600)
                }
            }
        }
    }
    
    private func formatDateAndDay(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: AppLanguage.current == .sv ? "sv_SE" : "en_US")
        formatter.dateFormat = "EEEE, MMMM d, yyyy"
        return formatter.string(from: date)
    }
}

#Preview {
    CalendarView()
}
