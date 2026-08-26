//
//  LanguageOnboardingView.swift
//  NeuroFlux
//
//  Shown on first launch so the user can choose Swedish or English.
//

import SwiftUI

struct LanguageOnboardingView: View {
    @AppStorage("has_selected_language") private var hasSelectedLanguage = false
    @State private var selectedLanguage: AppLanguage = AppLanguage.suggestedFromDevice

    var body: some View {
        ZStack {
            Color(uiColor: .systemBackground)
                .ignoresSafeArea()

            VStack(spacing: 32) {
                Spacer()

                Image(systemName: "heart.text.square.fill")
                    .font(.system(size: 72))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.pink, .purple],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                Text("Choose Language")
                    .font(.title)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.center)

                VStack(spacing: 12) {
                    ForEach(AppLanguage.allCases, id: \.rawValue) { language in
                        LanguageOptionButton(
                            language: language,
                            isSelected: selectedLanguage == language,
                            onSelect: { selectedLanguage = language }
                        )
                    }
                }
                .padding(.horizontal, 24)

                Button(action: completeOnboarding) {
                    Text(selectedLanguage == .sv ? "Fortsätt" : "Continue")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.accentColor)
                        .foregroundStyle(.white)
                        .cornerRadius(12)
                }
                .padding(.horizontal, 24)

                Spacer()
            }
        }
    }

    private func completeOnboarding() {
        AppLanguage.completeOnboarding(with: selectedLanguage)
        hasSelectedLanguage = true
    }
}

private struct LanguageOptionButton: View {
    let language: AppLanguage
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 16) {
                Text(language.flagEmoji)
                    .font(.title)

                Text(language.displayName)
                    .font(.headline)
                    .foregroundStyle(.primary)

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(isSelected ? Color.accentColor : Color.secondary.opacity(0.4))
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(Color(uiColor: .secondarySystemBackground))
            .cornerRadius(14)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    LanguageOnboardingView()
}
