import SwiftUI

struct AnalysisInputView: View {
    @ObservedObject var viewModel: MentalHealthViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appTheme) private var theme
    @State private var showingPaywall = false
    @State private var paywallReason: String?
    @State private var showingAIConsent = false
    
    private var screenBackground: Color {
        theme.backgroundColor ?? Color(uiColor: .systemGroupedBackground)
    }
    
    private var thoughtsBoxBackground: Color {
        theme.sectionBackgroundColor ?? Color(uiColor: .secondarySystemBackground)
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                screenBackground
                    .ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 24) {
                        headerSection
                        
                        inputSection
                        
                        if let error = viewModel.errorMessage {
                            errorSection(error)
                        }
                        
                        analyzeButton
                    }
                    .padding()
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle(L10n.shareYourThoughts())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.cancel()) {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showingPaywall) {
                PaywallView(reason: paywallReason)
            }
            .overlay {
                if showingAIConsent {
                    AIConsentSheet(isPresented: $showingAIConsent, onAccept: {
                        Task {
                            await viewModel.analyzeProblems()
                            if viewModel.currentAnalysis != nil {
                                await MainActor.run { dismiss() }
                            }
                        }
                    })
                }
            }
        }
    }
    
    private var headerSection: some View {
        let accent = theme.accentColor ?? .blue
        return VStack(spacing: 12) {
            Image(systemName: "heart.text.square.fill")
                .font(.system(size: 60))
                .foregroundStyle(
                    LinearGradient(
                        colors: [accent, accent.opacity(0.7)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            
            Text(L10n.letsUnderstand())
                .font(.title2)
                .fontWeight(.semibold)
                .multilineTextAlignment(.center)
            
            Text(L10n.analysisPromptDescription())
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top)
    }
    
    private var inputSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.yourThoughts())
                .font(.headline)
            
            TextEditor(text: $viewModel.userInput)
                .frame(minHeight: 200)
                .padding(8)
                .scrollContentBackground(.hidden)
                .background(thoughtsBoxBackground)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                )
                .disabled(viewModel.isAnalyzing)
            
            Text(L10n.charactersCount(viewModel.userInput.count))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
    
    private func errorSection(_ error: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
            
            Text(error)
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.orange.opacity(0.1))
        .cornerRadius(12)
    }
    
    private var analyzeButton: some View {
        Button(action: {
            let (canAnalyze, reason) = viewModel.canPerformAnalysis()
            if !canAnalyze {
                paywallReason = reason
                showingPaywall = true
                return
            }
            if !AIConsentManager.hasConsented {
                KeyboardDismisser.dismiss()
                showingAIConsent = true
                return
            }
            Task {
                await viewModel.analyzeProblems()
                if viewModel.currentAnalysis != nil {
                    dismiss()
                }
            }
        }) {
            HStack {
                if viewModel.isAnalyzing {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(0.8)
                } else {
                    Image(systemName: "sparkles")
                }
                
                Text(viewModel.isAnalyzing ? L10n.analyzing() : L10n.analyzeWithAI())
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(
                viewModel.userInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || viewModel.isAnalyzing
                ? Color.gray
                : (theme.accentColor ?? .blue)
            )
            .foregroundColor(.white)
            .cornerRadius(12)
        }
        .disabled(viewModel.userInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || viewModel.isAnalyzing)
    }
}

#Preview {
    AnalysisInputView(viewModel: MentalHealthViewModel())
}

