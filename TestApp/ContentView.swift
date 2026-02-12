//
//  ContentView.swift
//  NeuroFlux
//
//  Created by Mattias Eriksson Olli on 2025-10-27.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var mentalHealthVM = MentalHealthViewModel()
    @StateObject private var insightsVM: InsightsViewModel
    @StateObject private var aiCoachVM: AICoachViewModel
    @StateObject private var journalVM = DailyJournalViewModel()
    @StateObject private var calendarVM = CalendarViewModel()
    @StateObject private var soundsVM = SoundsViewModel()
    
    @State private var selectedTab = 0
    @State private var previousTab = 0
    @State private var showingMoreMenu = false
    @State private var showingCalendar = false
    @State private var calendarOpenToDate: Date?
    @State private var showingSounds = false
    @State private var showingSettings = false
    @AppStorage("appearance_mode") private var appearanceMode = "system"
    @AppStorage("app_language") private var appLanguage = "sv"
    @Environment(\.scenePhase) private var scenePhase

    private var tabItems: [TabItem] {
        [
            TabItem(id: 0, title: L10n.lifeAspects(), iconName: "heart.text.square.fill"),
            TabItem(id: 1, title: L10n.insights(), iconName: "chart.line.uptrend.xyaxis"),
            TabItem(id: 2, title: L10n.journal(), iconName: "book.pages.fill"),
            TabItem(id: 3, title: L10n.aiCoach(), iconName: "message.fill"),
            TabItem(id: 4, title: L10n.more(), iconName: "ellipsis.circle.fill")
        ]
    }

    init() {
        let mentalHealthVM = MentalHealthViewModel()
        let journalVM = DailyJournalViewModel()
        let calendarVM = CalendarViewModel()
        
        self._mentalHealthVM = StateObject(wrappedValue: mentalHealthVM)
        self._journalVM = StateObject(wrappedValue: journalVM)
        self._calendarVM = StateObject(wrappedValue: calendarVM)
        self._insightsVM = StateObject(wrappedValue: InsightsViewModel(mentalHealthVM: mentalHealthVM))
        self._aiCoachVM = StateObject(wrappedValue: AICoachViewModel(
            mentalHealthVM: mentalHealthVM,
            journalViewModel: journalVM,
            calendarViewModel: calendarVM
        ))
    }
    
    /// When More (tab 4) is selected, we still show the previous tab's content.
    /// Using this ensures we render the SAME view instance, so scroll position and state are preserved.
    private var effectiveContentTab: Int {
        selectedTab == 4 ? previousTab : selectedTab
    }

    var body: some View {
        ZStack {
            CustomTabView(selectedTab: $selectedTab, tabs: tabItems) { _ in
                // Always render the same structure keyed by effectiveContentTab.
                // All 4 views stay in the hierarchy; we only show one. This preserves view identity
                // so tapping More does not create a new LifeAspectsView etc. and reset the page.
                MainTabContent(
                    effectiveTab: effectiveContentTab,
                    mentalHealthVM: mentalHealthVM,
                    insightsVM: insightsVM,
                    journalVM: journalVM,
                    aiCoachVM: aiCoachVM,
                    calendarVM: calendarVM,
                    calendarOpenToDate: $calendarOpenToDate,
                    showingCalendar: $showingCalendar
                )
                .id(appLanguage)
            }
            .onChange(of: selectedTab) { oldValue, newValue in
                if newValue == 4 {
                    if !showingCalendar && !showingSounds {
                        showingMoreMenu = true
                    }
                } else {
                    if showingMoreMenu {
                        showingMoreMenu = false
                    }
                    previousTab = newValue
                }
            }
            .themedView(AppTheme.theme(withId: appearanceMode))
            .preferredColorScheme(AppTheme.theme(withId: appearanceMode).colorScheme)
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .background,
                   UserDefaults.standard.bool(forKey: "ai_coach_clear_chat_on_app_close") {
                    aiCoachVM.clearConversationHistory()
                }
            }
            
            if showingMoreMenu {
                ZStack {
                    // Overlay only covers content area – leaves tab bar tappable so user can tap any tab to go there and close menu
                    Color.black.opacity(0.001)
                        .ignoresSafeArea()
                        .contentShape(Rectangle())
                        .padding(.bottom, 100)
                        .onTapGesture {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                showingMoreMenu = false
                                selectedTab = previousTab
                            }
                        }
                    
                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            MorePopupMenu(
                                accentColor: AppTheme.theme(withId: appearanceMode).accentColor ?? .blue,
                                cardBackground: AppTheme.theme(withId: appearanceMode).sectionBackgroundColor ?? AppTheme.theme(withId: appearanceMode).cardBackgroundColor,
                                onCalendar: {
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        showingMoreMenu = false
                                    }
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                                        showingCalendar = true
                                    }
                                },
                                onSounds: {
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        showingMoreMenu = false
                                    }
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                                        showingSounds = true
                                    }
                                },
                                onSettings: {
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        showingMoreMenu = false
                                    }
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                                        showingSettings = true
                                        // Keep selectedTab at 4 (More) just like Calendar and Sounds
                                    }
                                }
                            )
                            .padding(.trailing, 16)
                            .padding(.bottom, 52)
                        }
                    }
                }
                .transition(.opacity)
                .allowsHitTesting(true)
            }
        }
        .fullScreenCover(isPresented: $showingCalendar, onDismiss: {
            selectedTab = previousTab
            calendarOpenToDate = nil
        }) {
            CalendarViewWrapper(showingCalendar: $showingCalendar, initialDate: $calendarOpenToDate, viewModel: calendarVM)
                .themedView(AppTheme.theme(withId: appearanceMode))
        }
        .fullScreenCover(isPresented: $showingSounds, onDismiss: {
            selectedTab = previousTab
        }) {
            SoundsViewWrapper(showingSounds: $showingSounds)
                .themedView(AppTheme.theme(withId: appearanceMode))
        }
        .sheet(isPresented: $showingSettings, onDismiss: {
            selectedTab = previousTab
        }) {
            let settingsTheme = AppTheme.theme(withId: appearanceMode)
            NavigationView {
                SettingsView()
                    .themedView(settingsTheme)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(L10n.done()) {
                                showingSettings = false
                            }
                        }
                    }
            }
            .tint(settingsTheme.accentColor ?? .blue)
        }
    }
}

// MARK: - Main Tab Content (preserves view identity when More is selected)
struct MainTabContent: View {
    let effectiveTab: Int
    @ObservedObject var mentalHealthVM: MentalHealthViewModel
    @ObservedObject var insightsVM: InsightsViewModel
    @ObservedObject var journalVM: DailyJournalViewModel
    @ObservedObject var aiCoachVM: AICoachViewModel
    @ObservedObject var calendarVM: CalendarViewModel
    @Binding var calendarOpenToDate: Date?
    @Binding var showingCalendar: Bool

    var body: some View {
        ZStack {
            LifeAspectsView(
                viewModel: mentalHealthVM,
                calendarVM: calendarVM,
                onOpenCalendarToDate: { date in
                    calendarOpenToDate = date
                    showingCalendar = true
                }
            )
            .opacity(effectiveTab == 0 ? 1 : 0)
            .allowsHitTesting(effectiveTab == 0)

            InsightsView(viewModel: insightsVM)
                .opacity(effectiveTab == 1 ? 1 : 0)
                .allowsHitTesting(effectiveTab == 1)

            DailyJournalView(viewModel: journalVM)
                .opacity(effectiveTab == 2 ? 1 : 0)
                .allowsHitTesting(effectiveTab == 2)

            AICoachView(viewModel: aiCoachVM)
                .opacity(effectiveTab == 3 ? 1 : 0)
                .allowsHitTesting(effectiveTab == 3)
        }
    }
}

struct CalendarViewWrapper: View {
    @Binding var showingCalendar: Bool
    @Binding var initialDate: Date?
    @ObservedObject var viewModel: CalendarViewModel
    
    var body: some View {
        CalendarView(viewModel: viewModel, initialDate: $initialDate)
            .environment(\.showingCalendar, $showingCalendar)
    }
}

struct SoundsViewWrapper: View {
    @Binding var showingSounds: Bool
    
    var body: some View {
        SoundsView()
            .environment(\.showingSounds, $showingSounds)
    }
}

struct MorePopupMenu: View {
    var accentColor: Color = .blue
    var cardBackground: Color?
    let onCalendar: () -> Void
    let onSounds: () -> Void
    let onSettings: () -> Void
    
    private var menuBackgroundColor: Color {
        cardBackground ?? Color(uiColor: .systemBackground)
    }
    
    private var menuBorderColor: Color {
        cardBackground != nil ? accentColor.opacity(0.3) : Color.gray.opacity(0.2)
    }
    
    var body: some View {
        VStack(spacing: 0) {
            Button(action: onCalendar) {
                HStack(spacing: 14) {
                    Image(systemName: "calendar")
                        .foregroundColor(.red)
                        .frame(width: 24)
                        .font(.system(size: 18))
                    
                    Text(L10n.calendarMenu())
                        .foregroundColor(.primary)
                        .font(.system(size: 16))
                    
                    Spacer()
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
                .contentShape(Rectangle())
            }
            
            Divider()
                .padding(.horizontal, 18)
            
            Button(action: onSounds) {
                HStack(spacing: 14) {
                    Image(systemName: "waveform")
                        .foregroundColor(accentColor)
                        .frame(width: 24)
                        .font(.system(size: 18))
                    
                    Text(L10n.soundsMenu())
                        .foregroundColor(.primary)
                        .font(.system(size: 16))
                    
                    Spacer()
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
                .contentShape(Rectangle())
            }
            
            Divider()
                .padding(.horizontal, 18)
            
            Button(action: onSettings) {
                HStack(spacing: 14) {
                    Image(systemName: "gearshape.fill")
                        .foregroundColor(.gray)
                        .frame(width: 24)
                        .font(.system(size: 18))
                    
                    Text(L10n.settingsMenu())
                        .foregroundColor(.primary)
                        .font(.system(size: 16))
                    
                    Spacer()
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
                .contentShape(Rectangle())
            }
        }
        .frame(width: 200)
        .background(
            menuBackgroundColor
                .shadow(color: .black.opacity(0.2), radius: 12, x: 0, y: -2)
        )
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(menuBorderColor, lineWidth: 0.5)
        )
    }
}

struct SettingsView: View {
    @AppStorage("app_language") private var appLanguage = "sv"
    @AppStorage("notifications_enabled") private var notificationsEnabled = true
    @AppStorage("appearance_mode") private var appearanceMode = "system"
    @AppStorage("haptic_feedback") private var hapticFeedback = true
    @ObservedObject var subscriptionManager = SubscriptionManager.shared
    @State private var showingPaywall = false
    @State private var refreshKey = UUID()
    
    private var currentTheme: AppTheme {
        AppTheme.theme(withId: appearanceMode)
    }
    
    private var preferredColorScheme: ColorScheme? {
        currentTheme.colorScheme
    }
    
    private var settingsRowBackground: Color {
        currentTheme.sectionBackgroundColor ?? currentTheme.cardBackgroundColor ?? Color(uiColor: .secondarySystemGroupedBackground)
    }
    
    var body: some View {
        Form {
            Section {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L10n.subscription())
                            .font(.headline)
                        Text(subscriptionManager.currentTier == .premium ? L10n.premium() : L10n.free())
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    
                    Spacer()
                    
                    if subscriptionManager.currentTier == .free {
                        Button(L10n.upgrade()) {
                            showingPaywall = true
                        }
                        .buttonStyle(.borderedProminent)
                    } else {
                        Image(systemName: "crown.fill")
                            .foregroundColor(.orange)
                    }
                }
                .listRowBackground(settingsRowBackground)
            } header: {
                Text(L10n.account())
            }
            
            Section {
                Picker(L10n.language(), selection: $appLanguage) {
                    ForEach(AppLanguage.allCases, id: \.rawValue) { lang in
                        Text(lang.displayName).tag(lang.rawValue)
                    }
                }
                .listRowBackground(settingsRowBackground)
                Toggle(L10n.notifications(), isOn: $notificationsEnabled)
                    .listRowBackground(settingsRowBackground)
                Toggle(L10n.hapticFeedback(), isOn: $hapticFeedback)
                    .listRowBackground(settingsRowBackground)
            } header: {
                Text(L10n.general())
            }
            
            Section {
                VStack(spacing: 8) {
                    // Standard themes (always available)
                    HStack(spacing: 8) {
                        ForEach([AppTheme.system, AppTheme.light, AppTheme.dark]) { theme in
                            ThemeOptionButton(
                                theme: theme,
                                isSelected: appearanceMode == theme.id,
                                isPremium: subscriptionManager.currentTier == .premium,
                                onSelect: {
                                    appearanceMode = theme.id
                                    refreshKey = UUID()
                                }
                            )
                        }
                    }
                    
                    // Premium themes
                    if subscriptionManager.currentTier == .premium {
                        Divider()
                            .padding(.vertical, 4)
                        
                        HStack(spacing: 8) {
                            ForEach([AppTheme.ocean, AppTheme.sunset, AppTheme.forest]) { theme in
                                ThemeOptionButton(
                                    theme: theme,
                                    isSelected: appearanceMode == theme.id,
                                    isPremium: true,
                                    onSelect: {
                                        appearanceMode = theme.id
                                        refreshKey = UUID()
                                    }
                                )
                            }
                        }
                    } else {
                        // Premium themes locked
                        Divider()
                            .padding(.vertical, 4)
                        
                        HStack(spacing: 8) {
                            ForEach([AppTheme.ocean, AppTheme.sunset, AppTheme.forest]) { theme in
                                ThemeOptionButton(
                                    theme: theme,
                                    isSelected: false,
                                    isPremium: false,
                                    onSelect: {
                                        showingPaywall = true
                                    }
                                )
                            }
                        }
                    }
                }
                .padding(.vertical, 4)
                .listRowBackground(settingsRowBackground)
            } header: {
                Text(L10n.theme())
            } footer: {
                if subscriptionManager.currentTier == .premium {
                    Text(L10n.themeFooterPremium())
                } else {
                    Text(L10n.themeFooterFree())
                }
            }
            
            Section {
                HStack {
                    Text(L10n.version())
                    Spacer()
                    Text("1.0.0")
                        .foregroundStyle(.secondary)
                }
                .listRowBackground(settingsRowBackground)
            } header: {
                Text(L10n.about())
            }
        }
        .scrollContentBackground(currentTheme.backgroundColor != nil ? .hidden : .automatic)
        .background(currentTheme.backgroundColor ?? Color(uiColor: .systemGroupedBackground))
        .tint(currentTheme.accentColor ?? .blue)
        .navigationTitle(L10n.settingsTitle())
        .navigationBarTitleDisplayMode(.inline)
        .preferredColorScheme(preferredColorScheme)
        .id(refreshKey)
        .sheet(isPresented: $showingPaywall) {
            PaywallView(reason: nil)
        }
    }
}

// MARK: - Theme Option Button
struct ThemeOptionButton: View {
    let theme: AppTheme
    let isSelected: Bool
    let isPremium: Bool
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            VStack(spacing: 6) {
                // Theme preview
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(previewBackgroundColor)
                        .frame(height: 60)
                    
                    // Show lock icon if locked
                    if theme.isPremium && !isPremium {
                        Image(systemName: "lock.fill")
                            .font(.title2)
                            .foregroundColor(.white.opacity(0.7))
                    } else {
                        // Show theme colors
                        HStack(spacing: 4) {
                            Circle()
                                .fill(theme.primaryColor ?? .blue)
                                .frame(width: 16, height: 16)
                            Circle()
                                .fill(theme.secondaryColor ?? .purple)
                                .frame(width: 16, height: 16)
                            if let accent = theme.accentColor {
                                Circle()
                                    .fill(accent)
                                    .frame(width: 16, height: 16)
                            }
                        }
                    }
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(isSelected ? (theme.accentColor ?? .blue) : Color.clear, lineWidth: 3)
                )
                
                // Theme name
                Text(L10n.themeName(for: theme.id))
                    .font(.caption)
                    .fontWeight(isSelected ? .semibold : .regular)
                    .foregroundColor(isSelected ? (theme.accentColor ?? .blue) : .primary)
                
                // Premium badge
                if theme.isPremium {
                    HStack(spacing: 2) {
                        Image(systemName: "crown.fill")
                            .font(.caption2)
                        Text(L10n.premium())
                            .font(.caption2)
                    }
                    .foregroundColor(.orange)
                }
            }
        }
        .buttonStyle(.plain)
    }
    
    private var previewBackgroundColor: Color {
        if theme.isPremium && !isPremium {
            return Color.gray.opacity(0.3)
        }
        
        if let bgColor = theme.backgroundColor {
            return bgColor
        }
        
        // Default previews for system/light/dark
        switch theme.id {
        case "system":
            return Color.gray.opacity(0.3)
        case "light":
            return Color.white
        case "dark":
            return Color.black
        default:
            return Color.gray
        }
    }
}

#Preview {
    ContentView()
}
