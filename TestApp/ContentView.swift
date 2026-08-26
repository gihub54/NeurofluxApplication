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
    @State private var showingMoreMenu = false
    @State private var calendarOpenToDate: Date?
    @State private var showingSounds = false
    @State private var showingSettings = false
    @AppStorage("appearance_mode") private var appearanceMode = "system"
    @AppStorage("app_language") private var appLanguage = "sv"
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var rootColorScheme
    @State private var isKeyboardVisible = false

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
    
    private var tabAccentUIColor: UIColor {
        let accent = AppTheme.theme(withId: appearanceMode).accentColor ?? .blue
        return UIColor(accent)
    }

    var body: some View {
        ZStack {
            NativeTabBarContainer(
                selectedTab: $selectedTab,
                calendarOpenToDate: $calendarOpenToDate,
                isKeyboardVisible: isKeyboardVisible,
                accentColor: tabAccentUIColor,
                theme: AppTheme.theme(withId: appearanceMode),
                mentalHealthVM: mentalHealthVM,
                insightsVM: insightsVM,
                journalVM: journalVM,
                aiCoachVM: aiCoachVM,
                calendarVM: calendarVM,
                onOpenCalendarToDate: { date in
                    calendarOpenToDate = date
                    selectedTab = 4
                },
                onOpenMoreMenu: {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                        showingMoreMenu = true
                    }
                }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea()
            .id("\(appLanguage)-\(appearanceMode)")
            .preferredColorScheme(AppTheme.theme(withId: appearanceMode).colorScheme)
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
                withAnimation(.easeOut(duration: 0.25)) { isKeyboardVisible = true }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
                withAnimation(.easeOut(duration: 0.25)) { isKeyboardVisible = false }
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .background,
                   UserDefaults.standard.bool(forKey: "ai_coach_clear_chat_on_app_close") {
                    aiCoachVM.clearConversationHistory()
                }
            }

            if showingMoreMenu {
                Color.black.opacity(0.35)
                    .ignoresSafeArea()
                    .transition(.opacity)
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showingMoreMenu = false
                        }
                    }

                VStack {
                    HStack {
                        Spacer()
                        MorePopupMenu(
                            accentColor: AppTheme.theme(withId: appearanceMode).accentColor ?? .blue,
                            cardBackground: AppTheme.theme(withId: appearanceMode).sectionBackgroundColor
                                ?? AppTheme.theme(withId: appearanceMode).cardBackgroundColor,
                            onSounds: {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    showingMoreMenu = false
                                }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                                    showingSounds = true
                                }
                            },
                            onSettings: {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    showingMoreMenu = false
                                }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                                    showingSettings = true
                                }
                            }
                        )
                        .padding(.trailing, 12)
                    }
                    .padding(.top, 52)
                    Spacer()
                }
                .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .topTrailing)))
            }
        }
        .fullScreenCover(isPresented: $showingSounds) {
            SoundsViewWrapper(showingSounds: $showingSounds, viewModel: soundsVM)
                .themedView(AppTheme.theme(withId: appearanceMode))
        }
        .sheet(isPresented: $showingSettings) {
            SettingsSheetContent(resolvedSystemColorScheme: rootColorScheme)
        }
    }
}

// MARK: - Settings Sheet (reads theme from AppStorage so it updates when user changes picker)
private struct SettingsSheetContent: View {
    let resolvedSystemColorScheme: ColorScheme
    @Environment(\.dismiss) private var dismiss
    @AppStorage("appearance_mode") private var appearanceMode = "system"
    
    private var settingsTheme: AppTheme {
        AppTheme.theme(withId: appearanceMode)
    }
    
    private var effectiveColorScheme: ColorScheme {
        settingsTheme.colorScheme ?? resolvedSystemColorScheme
    }
    
    private var barButtonForeground: Color {
        effectiveColorScheme == .dark ? Color.white : Color.primary
    }
    
    private var navBarBackground: Color {
        settingsTheme.backgroundColor ?? Color(uiColor: .systemBackground)
    }
    
    var body: some View {
        NavigationView {
            SettingsView()
                .themedView(settingsTheme)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(L10n.done()) {
                            dismiss()
                        }
                        .fontWeight(.medium)
                        .foregroundStyle(barButtonForeground)
                    }
                }
        }
        .tint(settingsTheme.accentColor ?? .blue)
        .preferredColorScheme(settingsTheme.colorScheme ?? resolvedSystemColorScheme)
        .toolbarColorScheme(effectiveColorScheme, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarBackground(navBarBackground, for: .navigationBar)
        .id(appearanceMode)
        .animation(.easeInOut(duration: 0.25), value: appearanceMode)
    }
}

// MARK: - Sounds Wrapper

struct SoundsViewWrapper: View {
    @Binding var showingSounds: Bool
    @ObservedObject var viewModel: SoundsViewModel
    
    var body: some View {
        SoundsView(viewModel: viewModel)
            .environment(\.showingSounds, $showingSounds)
    }
}

struct MorePopupMenu: View {
    var accentColor: Color = .blue
    var cardBackground: Color?
    let onSounds: () -> Void
    let onSettings: () -> Void
    
    private var menuBackgroundColor: Color {
        cardBackground ?? Color(uiColor: .systemBackground)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            menuRow(
                icon: "waveform",
                iconColor: accentColor,
                title: L10n.soundsMenu(),
                subtitle: L10n.soundsMenuSubtitle(),
                action: onSounds
            )

            Divider()
                .padding(.leading, 60)

            menuRow(
                icon: "gearshape.fill",
                iconColor: .gray,
                title: L10n.settingsMenu(),
                subtitle: L10n.settingsMenuSubtitle(),
                action: onSettings
            )
        }
        .frame(width: 260)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(menuBackgroundColor)
                .shadow(color: .black.opacity(0.18), radius: 20, y: 8)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }

    private func menuRow(
        icon: String,
        iconColor: Color,
        title: String,
        subtitle: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(iconColor.opacity(0.14))
                        .frame(width: 40, height: 40)
                    Image(systemName: icon)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(iconColor)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct SettingsView: View {
    @AppStorage("app_language") private var appLanguage = "sv"
    @AppStorage("notifications_enabled") private var notificationsEnabled = true
    @AppStorage("appearance_mode") private var appearanceMode = "system"
    @AppStorage("haptic_feedback") private var hapticFeedback = true
    @ObservedObject var subscriptionManager = SubscriptionManager.shared
    @State private var showingPaywall = false
    @State private var showingPrivacyPolicy = false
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
                Button(action: { showingPrivacyPolicy = true }) {
                    HStack {
                        Text(L10n.privacyPolicy())
                        Spacer()
                        Image(systemName: "doc.text")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .listRowBackground(settingsRowBackground)

                HStack {
                    Text(L10n.version())
                    Spacer()
                    Text("1.2")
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
        .sheet(isPresented: $showingPrivacyPolicy) {
            PrivacyPolicyFullScreenView(
                url: URL(string: "https://gihub54.github.io/neuroflux-privacy/")!,
                onDismiss: { showingPrivacyPolicy = false }
            )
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
