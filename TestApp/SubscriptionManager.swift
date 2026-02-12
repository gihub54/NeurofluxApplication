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
    
    static var today: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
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
            // Check if usage is from today
            if usage.date == DailyUsage.today {
                self.dailyUsage = usage
            } else {
                // New day, reset usage
                self.dailyUsage = DailyUsage(date: DailyUsage.today, chatMessagesSent: 0, analysesPerformed: 0)
            }
        } else {
            self.dailyUsage = DailyUsage(date: DailyUsage.today, chatMessagesSent: 0, analysesPerformed: 0)
        }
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
        return dailyUsage.chatMessagesSent < currentTier.dailyChatLimit
    }
    
    func recordChatMessage() {
        dailyUsage.chatMessagesSent += 1
        saveUsage()
    }
    
    func canPerformAnalysis() -> (can: Bool, reason: String?) {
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
        dailyUsage.analysesPerformed += 1
        UserDefaults.standard.set(DailyUsage.today, forKey: lastAnalysisKey)
        saveUsage()
    }
    
    func isSoundAvailable(_ soundId: String) -> Bool {
        return currentTier.availableSounds.contains(soundId)
    }
    
    func remainingChatMessages() -> Int {
        return max(0, currentTier.dailyChatLimit - dailyUsage.chatMessagesSent)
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
        dailyUsage = DailyUsage(date: DailyUsage.today, chatMessagesSent: 0, analysesPerformed: 0)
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
