import SwiftUI

private struct ShowingCalendarKey: EnvironmentKey {
    static let defaultValue: Binding<Bool> = .constant(false)
}

private struct ShowingSoundsKey: EnvironmentKey {
    static let defaultValue: Binding<Bool> = .constant(false)
}

extension EnvironmentValues {
    var showingCalendar: Binding<Bool> {
        get { self[ShowingCalendarKey.self] }
        set { self[ShowingCalendarKey.self] = newValue }
    }
    
    var showingSounds: Binding<Bool> {
        get { self[ShowingSoundsKey.self] }
        set { self[ShowingSoundsKey.self] = newValue }
    }
}
