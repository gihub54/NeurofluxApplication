//
//  NeuroFluxApp.swift
//  NeuroFlux
//
//  Created by Mattias Eriksson Olli on 2025-10-27.
//

import SwiftUI

@main
struct NeuroFluxApp: App {
    init() {
        AppLanguage.migrateExistingUsersIfNeeded()

        // Check subscription status on app launch
        Task {
            await SubscriptionManager.shared.checkSubscriptionStatus()
        }
    }

    var body: some Scene {
        WindowGroup {
            AppRootView()
        }
    }
}

private struct AppRootView: View {
    @AppStorage("has_selected_language") private var hasSelectedLanguage = false
    @AppStorage("appearance_mode") private var appearanceMode: String = "system"

    var body: some View {
        Group {
            if hasSelectedLanguage {
                ContentView()
            } else {
                LanguageOnboardingView()
            }
        }
        .preferredColorScheme(colorScheme)
    }

    private var colorScheme: ColorScheme? {
        switch appearanceMode {
        case "light":
            return .light
        case "dark":
            return .dark
        case "ocean", "sunset", "forest":
            return .light
        default:
            return nil
        }
    }
}
