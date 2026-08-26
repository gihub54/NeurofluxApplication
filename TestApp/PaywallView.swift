import SwiftUI

struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appTheme) private var theme
    private var isSwedish: Bool { L10n.isSwedish }
    @ObservedObject var subscriptionManager = SubscriptionManager.shared
    @State private var isLoading = false
    @State private var showError = false
    @State private var errorMessage = ""
    
    let reason: String?
    
    private var barButtonColor: Color {
        theme.accentColor ?? .blue
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 32) {
                    // Header
                    VStack(spacing: 12) {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 60))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.yellow, .orange],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        
                        Text(L10n.upgradeToPremium())
                            .font(.title)
                            .fontWeight(.bold)
                        
                        if let reason = reason {
                            Text(reason)
                                .font(.body)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        }
                    }
                    .padding(.top, 32)
                    
                    // Pricing
                    VStack(spacing: 16) {
                        HStack {
                            Text(L10n.premium())
                                .font(.title2)
                                .fontWeight(.bold)
                            Spacer()
                            VStack(alignment: .trailing, spacing: 4) {
                                Text("49 kr")
                                    .font(.title)
                                    .fontWeight(.bold)
                                Text(L10n.perMonth())
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding()
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(12)
                        
                        Text(L10n.paywallCancelAnytime())
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal)
                    
                    // Features comparison
                    VStack(alignment: .leading, spacing: 20) {
                        Text(L10n.whatsIncluded())
                            .font(.headline)
                            .padding(.horizontal)
                        
                        FeatureRow(
                            icon: "heart.text.square.fill",
                            title: L10n.lifeBlocks(),
                            freeValue: L10n.lifeBlocksFree(),
                            premiumValue: L10n.lifeBlocksPremium(),
                            isPremium: true
                        )
                        
                        FeatureRow(
                            icon: "waveform",
                            title: L10n.calmingSoundsFeature(),
                            freeValue: L10n.calmingSoundsFree(),
                            premiumValue: L10n.calmingSoundsPremium(),
                            isPremium: true
                        )
                        
                        FeatureRow(
                            icon: "message.fill",
                            title: L10n.aiCoachMessages(),
                            freeValue: L10n.aiCoachMessagesFree(),
                            premiumValue: L10n.aiCoachMessagesPremium(),
                            isPremium: true
                        )
                        
                        FeatureRow(
                            icon: "brain.head.profile",
                            title: L10n.morePersonalized(),
                            freeValue: L10n.morePersonalizedFree(),
                            premiumValue: L10n.morePersonalizedPremium(),
                            isPremium: true
                        )
                        
                        FeatureRow(
                            icon: "arrow.clockwise",
                            title: L10n.reanalyze(),
                            freeValue: L10n.reanalyzeFree(),
                            premiumValue: L10n.reanalyzePremium(),
                            isPremium: true
                        )
                    }
                    
                    // CTA Buttons
                    VStack(spacing: 12) {
                        Button(action: {
                            purchasePremium()
                        }) {
                            HStack {
                                if isLoading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                } else {
                                Text(L10n.startPremium())
                                    .fontWeight(.semibold)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                        }
                        .disabled(isLoading)
                        
                        Button(action: {
                            restorePurchases()
                        }) {
                            Text(L10n.restorePurchases())
                                .font(.subheadline)
                                .foregroundColor(.blue)
                        }
                        .disabled(isLoading)
                    }
                    .padding(.horizontal)
                    
                    // Terms
                    Text(L10n.subscriptionTerms())
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)

                    // Required: links to Privacy Policy and Terms of Use (EULA)
                    HStack(spacing: 16) {
                        Link(destination: URL(string: "https://gihub54.github.io/neuroflux-privacy/")!) {
                            Text(L10n.privacyPolicy())
                                .font(.caption)
                        }
                        Text("•")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Link(destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!) {
                            Text(L10n.termsOfUse())
                                .font(.caption)
                        }
                    }
                    .padding(.bottom, 32)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .tint(barButtonColor)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.paywallClose()) {
                        dismiss()
                    }
                }
            }
            .alert(L10n.errorTitle(), isPresented: $showError) {
                Button(L10n.ok()) { }
            } message: {
                Text(errorMessage)
            }
        }
    }
    
    private func purchasePremium() {
        isLoading = true
        
        Task {
            do {
                try await subscriptionManager.upgradeToPremium()
                
                await MainActor.run {
                    isLoading = false
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    if let subscriptionError = error as? SubscriptionError {
                        errorMessage = subscriptionError.errorDescription ?? error.localizedDescription
                    } else {
                        errorMessage = error.localizedDescription
                    }
                    showError = true
                }
            }
        }
    }
    
    private func restorePurchases() {
        isLoading = true
        
        Task {
            do {
                try await subscriptionManager.restorePurchases()
                
                await MainActor.run {
                    isLoading = false
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    if let subscriptionError = error as? SubscriptionError {
                        errorMessage = subscriptionError.errorDescription ?? error.localizedDescription
                    } else {
                        errorMessage = L10n.noPurchasesToRestore()
                    }
                    showError = true
                }
            }
        }
    }
}

struct FeatureRow: View {
    let icon: String
    let title: String
    let freeValue: String
    let premiumValue: String
    let isPremium: Bool
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(.blue)
                .frame(width: 32)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                HStack {
                    Text(freeValue)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    Image(systemName: "arrow.right")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    
                    Text(premiumValue)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.blue)
                }
            }
            
            Spacer()
            
            if isPremium {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
            }
        }
        .padding(.horizontal)
    }
}

#Preview {
    PaywallView(reason: "Upgrade to send more messages")
}

