//
//  NativeTabBarController.swift
//  NeuroFlux
//
//  UIKit tab bar hosting SwiftUI tab content.
//

import SwiftUI
import UIKit

final class ThemedTabBarController: UITabBarController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        view.backgroundColor = .clear

        for child in children {
            child.view.backgroundColor = .clear
        }
    }
}

struct TabScreenContentModifier: ViewModifier {
    let background: Color

    func body(content: Content) -> some View {
        content.background(background)
    }
}

extension View {
    func tabScreenContent(background: Color) -> some View {
        modifier(TabScreenContentModifier(background: background))
    }
}

// MARK: - More button (adjust `diameter` to change size; tab bar icons ≈ 25pt)
private enum MoreButtonMetrics {
    static let diameter: CGFloat = 27
    static let dotIconSize: CGFloat = 11
}

struct MoreMenuButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(Color.black)
                Image(systemName: "ellipsis")
                    .font(.system(size: MoreButtonMetrics.dotIconSize, weight: .bold))
                    .foregroundStyle(.white)
            }
            .frame(width: MoreButtonMetrics.diameter, height: MoreButtonMetrics.diameter)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(L10n.more())
    }
}

struct NativeTabBarContainer: UIViewControllerRepresentable {
    @Binding var selectedTab: Int
    @Binding var calendarOpenToDate: Date?
    var isKeyboardVisible: Bool
    var accentColor: UIColor
    var theme: AppTheme

    let mentalHealthVM: MentalHealthViewModel
    let insightsVM: InsightsViewModel
    let journalVM: DailyJournalViewModel
    let aiCoachVM: AICoachViewModel
    let calendarVM: CalendarViewModel
    var onOpenCalendarToDate: (Date) -> Void
    var onOpenMoreMenu: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIViewController(context: Context) -> UITabBarController {
        let tabBarController = ThemedTabBarController()
        context.coordinator.tabBarController = tabBarController
        context.coordinator.configure(
            tabBarController: tabBarController,
            parent: self
        )
        tabBarController.delegate = context.coordinator
        tabBarController.selectedIndex = min(max(selectedTab, 0), 4)

        if #available(iOS 18.0, *) {
            tabBarController.mode = .tabBar
        }

        return tabBarController
    }

    func updateUIViewController(_ tabBarController: UITabBarController, context: Context) {
        context.coordinator.parent = self
        context.coordinator.updateAccentColor(accentColor, theme: theme, on: tabBarController)

        if tabBarController.selectedIndex != selectedTab {
            tabBarController.selectedIndex = min(max(selectedTab, 0), 4)
        }

        tabBarController.tabBar.isHidden = isKeyboardVisible

        if let date = calendarOpenToDate {
            context.coordinator.setCalendarInitialDate(date)
            calendarOpenToDate = nil
        }
    }

    final class Coordinator: NSObject, UITabBarControllerDelegate {
        var parent: NativeTabBarContainer
        weak var tabBarController: UITabBarController?
        private var calendarInitialDate: Date?
        private var calendarHostingController: UIHostingController<AnyView>?

        init(parent: NativeTabBarContainer) {
            self.parent = parent
        }

        private func themed<V: View>(_ view: V) -> AnyView {
            AnyView(
                view
                    .themedView(parent.theme)
                    .preferredColorScheme(parent.theme.colorScheme)
                    .modifier(ThemedNavigationChromeModifier(theme: parent.theme))
            )
        }

        func configure(tabBarController: UITabBarController, parent: NativeTabBarContainer) {
            let openMore = parent.onOpenMoreMenu
            let tabs: [(String, String, UIViewController)] = [
                (
                    L10n.lifeAspects(),
                    "heart.text.square.fill",
                    hostingController(
                        themed(
                            LifeAspectsView(
                                viewModel: parent.mentalHealthVM,
                                calendarVM: parent.calendarVM,
                                onOpenCalendarToDate: parent.onOpenCalendarToDate,
                                onOpenMoreMenu: openMore
                            )
                        )
                    )
                ),
                (
                    L10n.insights(),
                    "chart.line.uptrend.xyaxis",
                    hostingController(
                        themed(
                            InsightsView(
                                viewModel: parent.insightsVM,
                                onOpenMoreMenu: openMore
                            )
                        )
                    )
                ),
                (
                    L10n.journal(),
                    "book.pages.fill",
                    hostingController(
                        themed(
                            DailyJournalView(
                                viewModel: parent.journalVM,
                                onOpenMoreMenu: openMore
                            )
                        )
                    )
                ),
                (
                    L10n.aiCoach(),
                    "message.fill",
                    hostingController(
                        themed(
                            AICoachView(
                                viewModel: parent.aiCoachVM,
                                onOpenMoreMenu: openMore
                            )
                        )
                    )
                ),
                (
                    L10n.calendar(),
                    "calendar",
                    makeCalendarController(parent: parent, onOpenMoreMenu: openMore)
                )
            ]

            tabBarController.viewControllers = tabs.map { title, icon, controller in
                controller.tabBarItem = UITabBarItem(
                    title: title,
                    image: UIImage(systemName: icon),
                    selectedImage: UIImage(systemName: icon)
                )
                return controller
            }

            applyAppearance(to: tabBarController, accentColor: parent.accentColor, theme: parent.theme)
        }

        private func makeCalendarController(parent: NativeTabBarContainer, onOpenMoreMenu: @escaping () -> Void) -> UIViewController {
            let hosting = UIHostingController(
                rootView: themed(
                    CalendarView(
                        viewModel: parent.calendarVM,
                        initialDate: Binding(
                            get: { self.calendarInitialDate },
                            set: { self.calendarInitialDate = $0 }
                        ),
                        showsCloseButton: false,
                        onOpenMoreMenu: onOpenMoreMenu
                    )
                )
            )
            hosting.view.backgroundColor = .clear
            calendarHostingController = hosting

            let navigation = UINavigationController(rootViewController: hosting)
            configureNavigationBar(navigation, theme: parent.theme)
            return navigation
        }

        func setCalendarInitialDate(_ date: Date) {
            calendarInitialDate = date
            guard let calendarHostingController else { return }
            calendarHostingController.rootView = themed(
                CalendarView(
                    viewModel: parent.calendarVM,
                    initialDate: Binding(
                        get: { self.calendarInitialDate },
                        set: { self.calendarInitialDate = $0 }
                    ),
                    showsCloseButton: false,
                    onOpenMoreMenu: parent.onOpenMoreMenu
                )
            )
        }

        func updateAccentColor(_ color: UIColor, theme: AppTheme, on tabBarController: UITabBarController) {
            applyAppearance(to: tabBarController, accentColor: color, theme: theme)
        }

        private func applyAppearance(to tabBarController: UITabBarController, accentColor: UIColor, theme: AppTheme) {
            let appearance = UITabBarAppearance()
            appearance.configureWithOpaqueBackground()
            appearance.backgroundColor = theme.uiBackgroundColor
            appearance.shadowColor = .clear

            tabBarController.tabBar.standardAppearance = appearance
            tabBarController.tabBar.scrollEdgeAppearance = appearance
            tabBarController.tabBar.tintColor = accentColor
            tabBarController.tabBar.unselectedItemTintColor = UIColor.secondaryLabel
            tabBarController.tabBar.isTranslucent = true
            tabBarController.view.backgroundColor = .clear
        }

        private func configureNavigationBar(_ navigation: UINavigationController, theme: AppTheme) {
            let appearance = UINavigationBarAppearance()
            appearance.configureWithTransparentBackground()
            appearance.backgroundColor = .clear
            appearance.shadowColor = .clear

            navigation.navigationBar.standardAppearance = appearance
            navigation.navigationBar.scrollEdgeAppearance = appearance
            navigation.navigationBar.compactAppearance = appearance
            navigation.navigationBar.isTranslucent = true
            navigation.navigationBar.prefersLargeTitles = false
            navigation.view.backgroundColor = .clear
        }

        private func hostingController(_ view: AnyView) -> UIViewController {
            let hosting = UIHostingController(rootView: view)
            hosting.view.backgroundColor = .clear

            let navigation = UINavigationController(rootViewController: hosting)
            configureNavigationBar(navigation, theme: parent.theme)
            return navigation
        }

        func tabBarController(_ tabBarController: UITabBarController, didSelect viewController: UIViewController) {
            parent.selectedTab = tabBarController.selectedIndex
        }
    }
}

private struct ThemedNavigationChromeModifier: ViewModifier {
    let theme: AppTheme

    func body(content: Content) -> some View {
        content
            .toolbarBackground(.hidden, for: .navigationBar)
    }
}
