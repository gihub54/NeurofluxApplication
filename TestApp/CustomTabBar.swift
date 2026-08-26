//
//  CustomTabBar.swift
//  NeuroFlux
//
//  Created for custom tab bar with native-like appearance
//

import SwiftUI

// MARK: - Tab Item Model
struct TabItem: Identifiable {
    let id: Int
    let title: String
    let iconName: String
}

// MARK: - Preference Key for tab label widths (dynamic indicator size)
struct TabLabelWidthKey: PreferenceKey {
    static var defaultValue: [Int: CGFloat] { [:] }
    static func reduce(value: inout [Int: CGFloat], nextValue: () -> [Int: CGFloat]) {
        value.merge(nextValue()) { _, n in n }
    }
}

// MARK: - Custom Tab Bar View
struct CustomTabBar: View {
    @Binding var selectedTab: Int
    let tabs: [TabItem]
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.appTheme) var theme
    
    @State private var dragOffset: CGFloat = 0
    @State private var isDragging = false
    @State private var pressedTab: Int? = nil
    @State private var longPressedTab: Int? = nil
    @State private var barScale: CGFloat = 1.0
    @State private var tabLabelWidths: [Int: CGFloat] = [:]
    
    // CUSTOMIZATION: Adjust these values to customize the tab bar appearance
    private let tabBarHeight: CGFloat = 65          // Height of the tab bar (increase for taller bar)
    private let horizontalPadding: CGFloat = 15      // Space from screen edges
    private let cornerRadius: CGFloat = 60           // Roundness of corners (matches your custom tab bar)
    private let bottomOffset: CGFloat = -15         // Distance from bottom of screen (negative = closer to bottom, ~0.5 cm)
    private let tabSpacing: CGFloat = -30              // Spacing between tabs (increase for more spread)
    private let indicatorPadding: CGFloat = 5        // Padding around the sliding indicator (larger = narrower indicator, avoids touching adjacent tabs)
    private let indicatorCornerRadius: CGFloat = 42 // Roundness of the sliding indicator (matches tab bar shape)
    
    var body: some View {
        GeometryReader { geometry in
            let tabWidth = (geometry.size.width - (tabSpacing * CGFloat(tabs.count - 1))) / CGFloat(tabs.count)
            let minIndicatorWidth: CGFloat = 44
            let maxIndicatorWidth = tabWidth - indicatorPadding * 2
            let labelWidth = tabLabelWidths[selectedTab] ?? 50
            let dynamicIndicatorWidth = min(maxIndicatorWidth, max(minIndicatorWidth, labelWidth + 36))
            
            // Center the visible indicator on the tab (offset accounts for .padding(.horizontal, indicatorPadding))
            let tabCenterX = CGFloat(selectedTab) * (tabWidth + tabSpacing) + tabWidth / 2
            let baseIndicatorOffset = tabCenterX - dynamicIndicatorWidth / 2 - indicatorPadding
            let finalIndicatorOffset = isDragging ? dragOffset : baseIndicatorOffset
            
            ZStack(alignment: .leading) {
                // Sliding indicator background – uniform semi-transparent gray
                RoundedRectangle(cornerRadius: indicatorCornerRadius)
                    .fill(indicatorBackgroundColor)
                    .overlay(
                        RoundedRectangle(cornerRadius: indicatorCornerRadius)
                            .stroke(Color.white.opacity(colorScheme == .dark ? 0.25 : 0.35), lineWidth: 1.2)
                            .padding(0.5)
                    )
                    .shadow(color: Color.black.opacity(0.2), radius: 8, x: 0, y: 3)
                    .shadow(color: Color.white.opacity(colorScheme == .dark ? 0.08 : 0.2), radius: 4, x: 0, y: -2)
                    .frame(width: dynamicIndicatorWidth)
                    .padding(.horizontal, indicatorPadding)
                    .padding(.vertical, 5)
                    .offset(x: finalIndicatorOffset)
                    .animation(.spring(response: 0.35, dampingFraction: 0.7), value: dynamicIndicatorWidth)
                    .animation(isDragging ? nil : .spring(response: 0.4, dampingFraction: 0.75), value: selectedTab)
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                isDragging = true
                                let newOffset = baseIndicatorOffset + value.translation.width
                                let minOffset: CGFloat = 0
                                let maxOffset = max(0, geometry.size.width - dynamicIndicatorWidth)
                                dragOffset = min(max(newOffset, minOffset), maxOffset)
                            }
                            .onEnded { value in
                                isDragging = false
                                let currentLeftEdge = baseIndicatorOffset + value.translation.width
                                let indicatorCenterX = currentLeftEdge + indicatorPadding + dynamicIndicatorWidth / 2
                                let nearestTab = Int(round((indicatorCenterX - tabWidth / 2) / (tabWidth + tabSpacing)))
                                let clampedTab = min(max(nearestTab, 0), tabs.count - 1)
                                
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                                    selectedTab = clampedTab
                                }
                                
                                let generator = UIImpactFeedbackGenerator(style: .light)
                                generator.impactOccurred()
                            }
                    )
                
                // Large glass bubble effect for long press (like UIKit), centered on tab
                if let longPressedTab = longPressedTab {
                    let tabCenterX = CGFloat(longPressedTab) * (tabWidth + tabSpacing) + tabWidth / 2
                    let bubbleWidth = tabWidth * 1.3
                    GlassBubbleEffect(colorScheme: colorScheme)
                        .frame(width: bubbleWidth, height: tabBarHeight * 0.85)
                        .offset(x: tabCenterX - bubbleWidth / 2)
                        .offset(y: 0)
                        .allowsHitTesting(false)
                        .transition(.scale.combined(with: .opacity))
                }
                
                // Tab buttons
                HStack(spacing: tabSpacing) {
                    ForEach(tabs) { tab in
                        TabBarButton(
                            tab: tab,
                            isSelected: selectedTab == tab.id,
                            isPressed: pressedTab == tab.id,
                            accentColor: theme.accentColor ?? .blue,
                            colorScheme: colorScheme
                        ) {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                                selectedTab = tab.id
                            }
                            // Haptic feedback
                            let generator = UIImpactFeedbackGenerator(style: .light)
                            generator.impactOccurred()
                        } onPressChanged: { isPressed in
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                                pressedTab = isPressed ? tab.id : nil
                            }
                        } onLongPressChanged: { isLongPressed in
                            // Move indicator immediately on long press (like UIKit)
                            if isLongPressed {
                                selectedTab = tab.id
                                // Haptic feedback for long press
                                let generator = UIImpactFeedbackGenerator(style: .medium)
                                generator.impactOccurred()
                            }
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) {
                                longPressedTab = isLongPressed ? tab.id : nil
                            }
                        }
                        .frame(width: tabWidth)
                    }
                }
                .onPreferenceChange(TabLabelWidthKey.self) { widths in
                    tabLabelWidths = widths
                }
            }
            .frame(height: tabBarHeight)
        }
        .frame(height: tabBarHeight)
        .background(
            ZStack {
                TransparentBlurView(removeAllFilters: false)
                if let themeBg = theme.backgroundColor {
                    themeBg.opacity(0.85)
                } else if colorScheme == .dark {
                    Color.black.opacity(0.3)
                } else {
                    Color.white.opacity(0.5)
                }
            }
        )
        .cornerRadius(cornerRadius)
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius)
                .stroke(Color.gray.opacity(colorScheme == .dark ? 0.2 : 0.15), lineWidth: 0.5)
        )
        .shadow(color: Color.black.opacity(0.15), radius: 10, x: 0, y: 2)
        .padding(.horizontal, horizontalPadding)
        .padding(.bottom, bottomOffset)
        .scaleEffect(barScale, anchor: .center)
        .onChange(of: selectedTab) { _, _ in
            guard !isDragging else { return }
            triggerMagnification()
        }
    }
    
    private func triggerMagnification() {
        withAnimation(.spring(response: 0.25, dampingFraction: 0.55)) {
            barScale = 1.06
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.65)) {
                barScale = 1.0
            }
        }
    }
    
    private var indicatorBackgroundColor: Color {
        if colorScheme == .dark {
            return Color.white.opacity(0.28)
        } else {
            return Color.gray.opacity(0.38)
        }
    }
}

// MARK: - Glass Bubble Effect (UIKit-style, exaggerated)
struct GlassBubbleEffect: View {
    let colorScheme: ColorScheme
    
    @State private var wavePhase: CGFloat = 0
    
    var body: some View {
        ZStack {
            // Outer glow (exaggerated)
            RoundedRectangle(cornerRadius: 35)
                .fill(
                    RadialGradient(
                        gradient: Gradient(colors: [
                            Color.white.opacity(colorScheme == .dark ? 0.3 : 0.45),
                            Color.white.opacity(0)
                        ]),
                        center: .center,
                        startRadius: 0,
                        endRadius: 100
                    )
                )
                .blur(radius: 30)
                .scaleEffect(1.0 + wavePhase * 0.12)
            
            // Main glass bubble (exaggerated gradients)
            RoundedRectangle(cornerRadius: 30)
                .fill(
                    LinearGradient(
                        gradient: Gradient(stops: [
                            .init(color: Color.white.opacity(colorScheme == .dark ? 0.5 : 0.7), location: 0),
                            .init(color: Color.white.opacity(colorScheme == .dark ? 0.25 : 0.45), location: 0.5),
                            .init(color: Color.white.opacity(colorScheme == .dark ? 0.15 : 0.25), location: 1)
                        ]),
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 30)
                        .fill(
                            LinearGradient(
                                gradient: Gradient(colors: [
                                    Color.white.opacity(colorScheme == .dark ? 0.55 : 0.75),
                                    Color.clear
                                ]),
                                startPoint: .top,
                                endPoint: .center
                            )
                        )
                        .padding(3)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 30)
                        .strokeBorder(
                            LinearGradient(
                                gradient: Gradient(stops: [
                                    .init(color: Color.white.opacity(colorScheme == .dark ? 0.65 : 0.85), location: 0),
                                    .init(color: Color.white.opacity(colorScheme == .dark ? 0.35 : 0.55), location: 0.3),
                                    .init(color: Color.white.opacity(colorScheme == .dark ? 0.2 : 0.35), location: 0.7),
                                    .init(color: Color.white.opacity(colorScheme == .dark ? 0.45 : 0.65), location: 1)
                                ]),
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 3
                        )
                )
                .blur(radius: 8)
                .shadow(color: Color.black.opacity(0.35), radius: 20, x: 0, y: 8)
                .shadow(color: Color.white.opacity(colorScheme == .dark ? 0.2 : 0.4), radius: 12, x: 0, y: -5)
                .scaleEffect(1.0 + wavePhase * 0.08)
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.35)) {
                wavePhase = 1.0
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.55)) {
                    wavePhase = 0.0
                }
            }
        }
    }
}

// MARK: - Tab Bar Button
struct TabBarButton: View {
    let tab: TabItem
    let isSelected: Bool
    let isPressed: Bool
    let accentColor: Color
    let colorScheme: ColorScheme
    let action: () -> Void
    let onPressChanged: (Bool) -> Void
    let onLongPressChanged: (Bool) -> Void
    
    // CUSTOMIZATION: Adjust these values to customize button appearance
    private let iconSize: CGFloat = 22              // Size of the icon
    private let iconTextSpacing: CGFloat = 2.7        // Space between icon and text
    private let fontSize: CGFloat = 10             // Text size
    private let bubbleScale: CGFloat = 1.8          // How much larger the bubble is than the icon
    private let iconPressScale: CGFloat = 1.35      // How much to magnify icon when pressed
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: iconTextSpacing) {
                Image(systemName: tab.iconName)
                    .font(.system(size: iconSize, weight: .regular))
                    .foregroundColor(isSelected ? accentColor : unselectedIconColor)
                    .frame(height: iconSize)
                
                Text(tab.title)
                    .font(.system(size: fontSize, weight: .medium))
                    .foregroundColor(isSelected ? accentColor : unselectedTextColor)
                    .lineLimit(1)
                    .background(
                        GeometryReader { geo in
                            Color.clear.preference(
                                key: TabLabelWidthKey.self,
                                value: [tab.id: geo.size.width]
                            )
                        }
                    )
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(LongPressDetectionButtonStyle(
            onPressChanged: onPressChanged,
            onLongPressChanged: onLongPressChanged
        ))
    }
    
    private var unselectedIconColor: Color {
        // Completely black icons for unselected state
        if colorScheme == .dark {
            return Color.white.opacity(0.65)
        } else {
            return Color.black  // Pure black
        }
    }
    
    private var unselectedTextColor: Color {
        if colorScheme == .dark {
            return Color(white: 0.55)
        } else {
            return Color.black  // Pure black text also
        }
    }
}

// MARK: - Long Press Detection Button Style
struct LongPressDetectionButtonStyle: ButtonStyle {
    let onPressChanged: (Bool) -> Void
    let onLongPressChanged: (Bool) -> Void
    
    @State private var pressTimer: Timer?
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { _, newValue in
                onPressChanged(newValue)
                
                if newValue {
                    // Start timer for long press detection (0.3 seconds like UIKit)
                    pressTimer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { _ in
                        onLongPressChanged(true)
                    }
                } else {
                    // Cancel timer and end long press
                    pressTimer?.invalidate()
                    pressTimer = nil
                    onLongPressChanged(false)
                }
            }
    }
}

// MARK: - Transparent Blur View
struct TransparentBlurView: UIViewRepresentable {
    let removeAllFilters: Bool
    
    func makeUIView(context: Context) -> UIVisualEffectView {
        let view = UIVisualEffectView(effect: UIBlurEffect(style: .systemChromeMaterial))
        view.backgroundColor = .clear
        
        return view
    }
    
    func updateUIView(_ uiView: UIVisualEffectView, context: Context) {
        DispatchQueue.main.async {
            if let backdropLayer = uiView.layer.sublayers?.first {
                if removeAllFilters {
                    backdropLayer.filters = []
                } else {
                    backdropLayer.opacity = 0.85
                }
            }
        }
    }
}

// MARK: - Custom Tab View Container
struct CustomTabView<Content: View>: View {
    @Binding var selectedTab: Int
    let tabs: [TabItem]
    var isKeyboardVisible: Bool = false
    @ViewBuilder let content: (Int) -> Content
    
    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .bottom) {
                // Content
                TabContent(selectedTab: selectedTab, content: content)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                
                // Custom Tab Bar – hidden when keyboard is visible
                if !isKeyboardVisible {
                    CustomTabBar(selectedTab: $selectedTab, tabs: tabs)
                }
            }
        }
    }
}

// MARK: - Tab Content
struct TabContent<Content: View>: View {
    let selectedTab: Int
    @ViewBuilder let content: (Int) -> Content
    
    var body: some View {
        content(selectedTab)
    }
}
