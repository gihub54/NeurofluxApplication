//
//  ThemeManager.swift
//  NeuroFlux
//
//  Created for custom theme support
//

import SwiftUI

// MARK: - Theme Definition
struct AppTheme: Identifiable, Equatable {
    let id: String
    let name: String
    let isPremium: Bool
    let colorScheme: ColorScheme?
    
    // Custom colors for premium themes
    let primaryColor: Color?
    let secondaryColor: Color?
    let backgroundColor: Color?
    /// Lighter than background; used for cards and content panels.
    let cardBackgroundColor: Color?
    /// Darker than card; used for Settings rows and Calendar month boxes.
    let sectionBackgroundColor: Color?
    let textColor: Color?
    let accentColor: Color?
    
    static let system = AppTheme(
        id: "system",
        name: "System",
        isPremium: false,
        colorScheme: nil,
        primaryColor: nil,
        secondaryColor: nil,
        backgroundColor: nil,
        cardBackgroundColor: nil,
        sectionBackgroundColor: nil,
        textColor: nil,
        accentColor: nil
    )
    
    static let light = AppTheme(
        id: "light",
        name: "Light",
        isPremium: false,
        colorScheme: .light,
        primaryColor: nil,
        secondaryColor: nil,
        backgroundColor: nil,
        cardBackgroundColor: nil,
        sectionBackgroundColor: nil,
        textColor: nil,
        accentColor: Color.blue
    )
    
    static let dark = AppTheme(
        id: "dark",
        name: "Dark",
        isPremium: false,
        colorScheme: .dark,
        primaryColor: nil,
        secondaryColor: nil,
        backgroundColor: nil,
        cardBackgroundColor: nil,
        sectionBackgroundColor: nil,
        textColor: nil,
        accentColor: Color.blue
    )
    
    // MARK: - Premium Themes (light palettes: bg darkest, section darker, card lightest)
    
    static let ocean = AppTheme(
        id: "ocean",
        name: "Ocean",
        isPremium: true,
        colorScheme: .light,
        primaryColor: Color(red: 0.2, green: 0.5, blue: 0.75),
        secondaryColor: Color(red: 0.4, green: 0.7, blue: 0.9),
        backgroundColor: Color(red: 0.55, green: 0.72, blue: 0.82),
        cardBackgroundColor: Color(red: 0.90, green: 0.95, blue: 0.99),
        sectionBackgroundColor: Color(red: 0.72, green: 0.84, blue: 0.92),
        textColor: Color(red: 0.1, green: 0.2, blue: 0.35),
        accentColor: Color(red: 0.2, green: 0.55, blue: 0.85)
    )
    
    static let sunset = AppTheme(
        id: "sunset",
        name: "Sunset",
        isPremium: true,
        colorScheme: .light,
        primaryColor: Color(red: 0.85, green: 0.4, blue: 0.35),
        secondaryColor: Color(red: 0.95, green: 0.6, blue: 0.5),
        backgroundColor: Color(red: 0.86, green: 0.72, blue: 0.62),
        cardBackgroundColor: Color(red: 0.99, green: 0.96, blue: 0.93),
        sectionBackgroundColor: Color(red: 0.92, green: 0.82, blue: 0.75),
        textColor: Color(red: 0.3, green: 0.2, blue: 0.2),
        accentColor: Color(red: 0.9, green: 0.45, blue: 0.35)
    )
    
    static let forest = AppTheme(
        id: "forest",
        name: "Forest",
        isPremium: true,
        colorScheme: .light,
        primaryColor: Color(red: 0.2, green: 0.5, blue: 0.35),
        secondaryColor: Color(red: 0.4, green: 0.65, blue: 0.45),
        backgroundColor: Color(red: 0.60, green: 0.76, blue: 0.68),
        cardBackgroundColor: Color(red: 0.94, green: 0.97, blue: 0.95),
        sectionBackgroundColor: Color(red: 0.78, green: 0.88, blue: 0.82),
        textColor: Color(red: 0.15, green: 0.25, blue: 0.2),
        accentColor: Color(red: 0.25, green: 0.6, blue: 0.4)
    )
    
    static let allThemes: [AppTheme] = [
        .system, .light, .dark,
        .ocean, .sunset, .forest
    ]
    
    static func theme(withId id: String) -> AppTheme {
        allThemes.first { $0.id == id } ?? .system
    }

    var uiBackgroundColor: UIColor {
        if let backgroundColor {
            return UIColor(backgroundColor)
        }
        return UIColor.systemBackground
    }
}

// MARK: - Theme Manager
class ThemeManager: ObservableObject {
    static let shared = ThemeManager()
    
    @Published var currentTheme: AppTheme = .system
    
    private init() {
        loadTheme()
    }
    
    func loadTheme() {
        let themeId = UserDefaults.standard.string(forKey: "appearance_mode") ?? "system"
        currentTheme = AppTheme.theme(withId: themeId)
    }
    
    func setTheme(_ theme: AppTheme) {
        currentTheme = theme
        UserDefaults.standard.set(theme.id, forKey: "appearance_mode")
    }
}

// MARK: - Environment Key
struct ThemeEnvironmentKey: EnvironmentKey {
    static let defaultValue: AppTheme = .system
}

extension EnvironmentValues {
    var appTheme: AppTheme {
        get { self[ThemeEnvironmentKey.self] }
        set { self[ThemeEnvironmentKey.self] = newValue }
    }
}

// MARK: - Theme View Modifier (no global tint – accent applied only where needed)
struct ThemedViewModifier: ViewModifier {
    let theme: AppTheme

    func body(content: Content) -> some View {
        content
            .background(theme.backgroundColor ?? Color(uiColor: .systemBackground))
            .environment(\.appTheme, theme)
    }
}

extension View {
    func themedView(_ theme: AppTheme) -> some View {
        modifier(ThemedViewModifier(theme: theme))
    }
}

// MARK: - Themed Card Background
extension View {
    func themedCardBackground() -> some View {
        modifier(ThemedCardBackgroundModifier())
    }
}

struct ThemedCardBackgroundModifier: ViewModifier {
    @Environment(\.appTheme) var theme
    
    func body(content: Content) -> some View {
        content
            .background(theme.cardBackgroundColor ?? Color.gray.opacity(0.1))
    }
}
