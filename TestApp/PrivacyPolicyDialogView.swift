//
//  PrivacyPolicyDialogView.swift
//  NeuroFlux
//
//  Privacy policy: full-screen sheet (Settings) and optional centered dialog.
//

import SwiftUI
import WebKit

private struct WebView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

struct PrivacyPolicyDialogView: View {
    let url: URL
    let onDismiss: () -> Void

    private let dialogWidthFraction: CGFloat = 0.88
    private let dialogHeightFraction: CGFloat = 0.48

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.opacity(0.45)
                    .ignoresSafeArea()
                    .onTapGesture(perform: onDismiss)

                VStack(spacing: 0) {
                    HStack {
                        Text(L10n.privacyPolicy())
                            .font(.headline)
                        Spacer()
                        Button(action: onDismiss) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color(uiColor: .secondarySystemGroupedBackground))

                    WebView(url: url)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .frame(
                    width: geometry.size.width * dialogWidthFraction,
                    height: geometry.size.height * dialogHeightFraction
                )
                .background(Color(uiColor: .systemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .shadow(color: .black.opacity(0.25), radius: 24, y: 8)
                .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
            }
        }
    }
}

// MARK: - Full-screen privacy policy (used from Settings)
struct PrivacyPolicyFullScreenView: View {
    let url: URL
    let onDismiss: () -> Void

    var body: some View {
        NavigationStack {
            WebView(url: url)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle(L10n.privacyPolicy())
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(L10n.done()) {
                            onDismiss()
                        }
                    }
                }
        }
    }
}
