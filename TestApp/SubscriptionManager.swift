import Foundation
import StoreKit


// MARK: - Subscription Types
enum SubscriptionTier: String, Codable {
    case free = "free"
    case premium = "premium"
    
    var maxLifeBlocks: Int {
        switch self {
        case .free: return 7
        case .premium: return 10
        }
    }
    
    var availableSounds: [String] {
        switch self {
        case .free: return ["rain", "ocean", "whitenoise"]
        case .premium: return ["rain", "ocean", "whitenoise", "forest", "thunder", "fire", "wind", "stream", "waterfall", "binaural40hz", "binaural10hz", "binaural6hz", "binaural2hz"]
        }
    }
    
    var dailyChatLimit: Int {
        switch self {
        case .free: return 5
        case .premium: return 100
        }
    }
    
    var canAnalyzeMultipleTimes: Bool {
        switch self {
        case .free: return false
        case .premium: return true
        }
    }
    
    var hasCalendarAnalysis: Bool {
        switch self {
        case .free: return false
        case .premium: return true
        }
    }
}

// MARK: - Usage Tracking
struct DailyUsage: Codable {
    var date: String // YYYY-MM-DD format
    var chatMessagesSent: Int
    var analysesPerformed: Int
    /// Wall-clock time when the current usage period started (anti clock-skew).
    var periodStartWallTime: TimeInterval?
    /// System uptime when the current usage period started (anti clock-skew).
    var periodStartUptime: TimeInterval?

    static var today: String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }

    static func fresh() -> DailyUsage {
        DailyUsage(
            date: today,
            chatMessagesSent: 0,
            analysesPerformed: 0,
            periodStartWallTime: Date().timeIntervalSince1970,
            periodStartUptime: ProcessInfo.processInfo.systemUptime
        )
    }

    mutating func ensurePeriodMarkers() -> Bool {
        var didChange = false
        if periodStartWallTime == nil {
            periodStartWallTime = Date().timeIntervalSince1970
            didChange = true
        }
        if periodStartUptime == nil {
            periodStartUptime = ProcessInfo.processInfo.systemUptime
            didChange = true
        }
        return didChange
    }
}

// MARK: - Subscription Manager
@MainActor
final class SubscriptionManager: ObservableObject {
    static let shared = SubscriptionManager()
    
    @Published var currentTier: SubscriptionTier = .free
    @Published var dailyUsage: DailyUsage
    
    private let tierKey = "subscription_tier"
    private let usageKey = "daily_usage"
    private let lastAnalysisKey = "last_analysis_date"
    
    /// Minimum real elapsed wall time before a calendar-day reset is accepted after reboot.
    private let minimumElapsedAfterReboot: TimeInterval = 6 * 3600
    /// If wall clock advanced this much more than uptime, treat as forward clock skew.
    private let forwardClockSkewTolerance: TimeInterval = 2 * 3600
    
    // Product ID for premium subscription (you'll create this in App Store Connect)
    private let premiumProductID = "com.neuroflux.premium.monthly"
    
    private init() {
        // Load saved tier
        if let savedTier = UserDefaults.standard.string(forKey: tierKey),
           let tier = SubscriptionTier(rawValue: savedTier) {
            self.currentTier = tier
        } else {
            self.currentTier = .free
        }
        
        // Load or create daily usage
        if let data = UserDefaults.standard.data(forKey: usageKey),
           let usage = try? JSONDecoder().decode(DailyUsage.self, from: data) {
            self.dailyUsage = usage
        } else {
            self.dailyUsage = DailyUsage.fresh()
        }

        reconcileUsagePeriodIfNeeded()
    }
    
    // MARK: - Subscription Management
    
    func upgradeToPremium() async throws {
        // Load available products
        let products = try await Product.products(for: [premiumProductID])
        
        guard let product = products.first else {
            throw SubscriptionError.productNotFound
        }
        
        // Attempt purchase
        let result = try await product.purchase()
        
        switch result {
        case .success(let verification):
            // Verify the transaction
            switch verification {
            case .verified(let transaction):
                // Transaction is valid, upgrade to premium
                currentTier = .premium
                saveTier()
                
                // Finish the transaction
                await transaction.finish()
                
            case .unverified(_, let error):
                // Transaction couldn't be verified
                throw SubscriptionError.unverified(error)
            }
            
        case .userCancelled:
            throw SubscriptionError.cancelled
            
        case .pending:
            throw SubscriptionError.pending
            
        @unknown default:
            throw SubscriptionError.unknown
        }
    }
    
    func restorePurchases() async throws {
        // Check for active subscriptions
        var hasActiveSubscription = false
        
        for await result in Transaction.currentEntitlements {
            switch result {
            case .verified(let transaction):
                // Check if this is our premium subscription
                if transaction.productID == premiumProductID {
                    // Check if subscription is still active
                    if transaction.revocationDate == nil {
                        hasActiveSubscription = true
                        currentTier = .premium
                        saveTier()
                    }
                }
            case .unverified:
                // Skip unverified transactions
                continue
            }
        }
        
        if !hasActiveSubscription {
            throw SubscriptionError.noActiveSubscription
        }
    }
    
    // Check subscription status on app launch
    func checkSubscriptionStatus() async {
        var hasActiveSubscription = false
        
        for await result in Transaction.currentEntitlements {
            switch result {
            case .verified(let transaction):
                if transaction.productID == premiumProductID,
                   transaction.revocationDate == nil {
                    hasActiveSubscription = true
                    break
                }
            case .unverified:
                continue
            }
        }
        
        if hasActiveSubscription {
            currentTier = .premium
        } else {
            currentTier = .free
        }
        saveTier()
    }
    
    // MARK: - Usage Tracking
    
    func canSendChatMessage() -> Bool {
        // Reconcile only when the calendar day may have changed — never on every same-day read.
        if dailyUsage.date != DailyUsage.today {
            reconcileUsagePeriodIfNeeded()
        }
        return dailyUsage.chatMessagesSent < currentTier.dailyChatLimit
    }
    
    func recordChatMessage() {
        reconcileUsagePeriodIfNeeded()
        var updated = dailyUsage
        updated.chatMessagesSent += 1
        updated.ensurePeriodMarkers()
        dailyUsage = updated
        saveUsage()
    }
    
    func canPerformAnalysis() -> (can: Bool, reason: String?) {
        reconcileUsagePeriodIfNeeded()
        if currentTier.canAnalyzeMultipleTimes {
            return (true, nil)
        }
        
        // Free tier: check if analysis was done today
        if let lastAnalysis = UserDefaults.standard.string(forKey: lastAnalysisKey),
           lastAnalysis == DailyUsage.today {
            return (false, "Free users can only analyze once per day. Upgrade to Premium for unlimited analyses!")
        }
        
        return (true, nil)
    }
    
    func recordAnalysis() {
        reconcileUsagePeriodIfNeeded()
        var updated = dailyUsage
        updated.analysesPerformed += 1
        updated.ensurePeriodMarkers()
        dailyUsage = updated
        UserDefaults.standard.set(DailyUsage.today, forKey: lastAnalysisKey)
        saveUsage()
    }
    
    func isSoundAvailable(_ soundId: String) -> Bool {
        return currentTier.availableSounds.contains(soundId)
    }
    
    /// Safe to call from SwiftUI view bodies — no published-state mutation.
    func remainingChatMessages() -> Int {
        max(0, currentTier.dailyChatLimit - dailyUsage.chatMessagesSent)
    }
    
    // MARK: - Day / clock-skew reconciliation

    /// Resets daily limits only on a legitimate calendar-day change.
    /// Blocks the common “set clock forward → free messages → set clock back” exploit.
    /// Only writes `@Published dailyUsage` when something actually changes (avoids view update loops).
    private func reconcileUsagePeriodIfNeeded() {
        var updated = dailyUsage
        let markersAdded = updated.ensurePeriodMarkers()
        let today = DailyUsage.today
        var didChange = markersAdded

        defer {
            if didChange {
                dailyUsage = updated
                saveUsage()
            }
        }

        if updated.date == today {
            return
        }

        // Clock rolled backwards: keep counts so limits can't be refreshed by rewinding time.
        if updated.date > today {
            updated.date = today
            didChange = true
            return
        }

        // Calendar day moved forward — verify it wasn't just a manual clock jump.
        let wallNow = Date().timeIntervalSince1970
        let uptimeNow = ProcessInfo.processInfo.systemUptime
        let wallStart = updated.periodStartWallTime ?? wallNow
        let uptimeStart = updated.periodStartUptime ?? uptimeNow

        let wallElapsed = wallNow - wallStart
        let uptimeElapsed = uptimeNow - uptimeStart

        if uptimeElapsed >= 0 {
            let forwardSkew = wallElapsed - uptimeElapsed
            if forwardSkew > forwardClockSkewTolerance {
                // Device clock jumped ahead relative to real uptime — do not reset.
                updated.date = today
                didChange = true
                return
            }
            // Legitimate overnight / new day while device stayed up.
            updated = DailyUsage.fresh()
            didChange = true
            return
        }

        // Device rebooted since period start — uptime can't validate skew.
        // Allow reset only if a meaningful amount of wall time has also passed.
        if wallElapsed >= minimumElapsedAfterReboot {
            updated = DailyUsage.fresh()
        } else {
            updated.date = today
        }
        didChange = true
    }
    
    // MARK: - Persistence
    
    private func saveTier() {
        UserDefaults.standard.set(currentTier.rawValue, forKey: tierKey)
    }
    
    private func saveUsage() {
        if let data = try? JSONEncoder().encode(dailyUsage) {
            UserDefaults.standard.set(data, forKey: usageKey)
        }
    }
    
    // MARK: - Debug/Testing
    
    func setTierForTesting(_ tier: SubscriptionTier) {
        currentTier = tier
        saveTier()
    }
    
    func resetDailyUsage() {
        dailyUsage = DailyUsage.fresh()
        saveUsage()
    }
}

// MARK: - Subscription Errors
enum SubscriptionError: LocalizedError {
    case productNotFound
    case cancelled
    case pending
    case unverified(Error)
    case unknown
    case noActiveSubscription
    
    var errorDescription: String? {
        switch self {
        case .productNotFound:
            return "Premium subscription product not found. Please try again later."
        case .cancelled:
            return "Purchase was cancelled."
        case .pending:
            return "Purchase is pending approval. Please wait."
        case .unverified(let error):
            return "Purchase could not be verified: \(error.localizedDescription)"
        case .unknown:
            return "An unknown error occurred. Please try again."
        case .noActiveSubscription:
            return "No active subscription found to restore."
        }
    }
}
