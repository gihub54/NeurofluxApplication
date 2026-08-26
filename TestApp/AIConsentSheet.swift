//
//  AIConsentSheet.swift
//  NeuroFlux
//
//  Shown once before first use of AI features (analysis or coach) to satisfy
//  App Store guidelines on disclosing data use and obtaining permission.
//

import SwiftUI
import UIKit

enum AIConsentManager {
    private static let key = "ai_data_consent_given"

    static var hasConsented: Bool {
        UserDefaults.standard.bool(forKey: key)
    }

    static func markConsented() {
        UserDefaults.standard.set(true, forKey: key)
    }
}

enum KeyboardDismisser {
    static func dismiss() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
    }
}

struct AIConsentSheet: View {
    @Binding var isPresented: Bool
    let onAccept: () -> Void
    @Environment(\.appTheme) private var theme

    private let dialogWidthFraction: CGFloat = 0.9

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.opacity(0.55)
                    .ignoresSafeArea()
                    .onTapGesture { }

                VStack(spacing: 0) {
                    headerSection

                    ScrollView {
                        VStack(alignment: .leading, spacing: 20) {
                            infoCard(
                                icon: "doc.text.fill",
                                iconColor: .blue,
                                title: L10n.aiDataConsentWhatTitle(),
                                body: L10n.aiDataConsentWhatBody()
                            )

                            infoCard(
                                icon: "arrow.triangle.branch",
                                iconColor: .purple,
                                title: L10n.aiDataConsentWhoTitle(),
                                body: L10n.aiDataConsentWhoBody()
                            )

                            HStack(spacing: 6) {
                                Image(systemName: "link")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(L10n.aiDataConsentReadMore())
                                    .foregroundStyle(.secondary)
                                Link(L10n.privacyPolicy(), destination: URL(string: "https://gihub54.github.io/neuroflux-privacy/")!)
                            }
                            .font(.subheadline)
                            .padding(.top, 4)

                            Button(action: {
                                AIConsentManager.markConsented()
                                isPresented = false
                                onAccept()
                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: "checkmark.shield.fill")
                                    Text(L10n.aiDataConsentAccept())
                                }
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .background(theme.accentColor ?? .blue)
                                .foregroundStyle(.white)
                                .cornerRadius(14)
                            }
                            .buttonStyle(.plain)
                            .padding(.top, 4)
                        }
                        .padding(22)
                    }
                }
                .frame(width: geometry.size.width * dialogWidthFraction)
                .background(
                    RoundedRectangle(cornerRadius: 24)
                        .fill(Color(uiColor: .systemBackground))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(Color.primary.opacity(0.08), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.22), radius: 36, y: 14)
                .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
            }
        }
        .onAppear {
            KeyboardDismisser.dismiss()
        }
    }

    private var headerSection: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [(theme.accentColor ?? .blue).opacity(0.25), .purple.opacity(0.15)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 64, height: 64)

                Image(systemName: "hand.raised.fill")
                    .font(.title)
                    .foregroundStyle(theme.accentColor ?? .blue)
            }
            .padding(.top, 24)

            Text(L10n.aiDataConsentTitle())
                .font(.title3)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)

            Text(L10n.aiDataConsentSubtitle())
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
                .padding(.bottom, 8)
        }
        .frame(maxWidth: .infinity)
        .overlay(alignment: .topTrailing) {
            Button(action: { isPresented = false }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.title2)
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(.secondary)
            }
            .padding(16)
        }
    }

    private func infoCard(icon: String, iconColor: Color, title: String, body: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(iconColor.opacity(0.14))
                    .frame(width: 40, height: 40)
                Image(systemName: icon)
                    .font(.body)
                    .foregroundStyle(iconColor)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Text(body)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .cornerRadius(14)
    }
}
