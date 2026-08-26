import SwiftUI

struct SoundsView: View {
    @ObservedObject var viewModel: SoundsViewModel
    @ObservedObject var subscriptionManager = SubscriptionManager.shared
    @Environment(\.appTheme) private var theme
    @Environment(\.showingSounds) private var showingSounds
    @State private var showingPaywall = false
    
    let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]
    
    private var screenBackground: Color {
        theme.backgroundColor ?? Color(uiColor: .systemBackground)
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    headerSection
                    
                    if let currentSound = viewModel.currentSound {
                        nowPlayingSection(currentSound)
                    }
                    
                    soundsGrid
                }
                .padding()
                .padding(.bottom, 40)
            }
            .background(screenBackground)
            .tint(theme.accentColor ?? .blue)
            .navigationTitle(L10n.sounds())
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(L10n.close()) {
                        withAnimation {
                            showingSounds.wrappedValue = false
                        }
                    }
                }
            }
            .sheet(isPresented: $showingPaywall) {
                PaywallView(reason: L10n.paywallSoundsReason())
            }
        }
    }
    
    private var headerSection: some View {
        let accent = theme.accentColor ?? .blue
        return VStack(spacing: 12) {
            Image(systemName: "waveform.circle.fill")
                .font(.system(size: 60))
                .foregroundStyle(
                    LinearGradient(
                        colors: [accent, accent.opacity(0.7)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            
            Text(L10n.calmingSounds())
                .font(.title2)
                .fontWeight(.bold)
            
            Text(L10n.calmingSoundsDescription())
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .padding(.vertical)
    }
    
    private func nowPlayingSection(_ sound: Sound) -> some View {
        let accent = theme.accentColor ?? .blue
        return VStack(spacing: 16) {
            HStack {
                Image(systemName: "speaker.wave.3.fill")
                    .foregroundStyle(accent)
                Text(L10n.nowPlaying())
                    .font(.headline)
                Spacer()
                
                Button(action: {
                    viewModel.dismissNowPlaying()
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            
            VStack(spacing: 12) {
                HStack {
                    Image(systemName: sound.icon)
                        .font(.title)
                        .foregroundColor(accent)
                    
                    VStack(alignment: .leading) {
                        Text(L10n.soundName(sound.id))
                            .font(.headline)
                        Text(L10n.soundDescription(sound.id))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    Spacer()
                    
                    Button(action: {
                        if viewModel.isPlaying {
                            viewModel.pauseSound()
                        } else {
                            viewModel.resumeSound()
                        }
                    }) {
                        Image(systemName: viewModel.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(.system(size: 44))
                            .foregroundColor(accent)
                    }
                    .buttonStyle(.plain)
                }
                
                VStack(spacing: 8) {
                    HStack {
                        Image(systemName: "speaker.fill")
                            .font(.caption)
                        Text(L10n.volume())
                            .font(.subheadline)
                        Spacer()
                        Text("\(Int(viewModel.volume * 100))%")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    
                    Slider(value: $viewModel.volume, in: 0...1) {
                        Text(L10n.volume())
                    }
                    .tint(accent)
                    .onChange(of: viewModel.volume) { _, newValue in
                        viewModel.updateVolume(newValue)
                    }
                }
            }
            .padding()
            .background(accent.opacity(0.1))
            .cornerRadius(12)
        }
        .padding()
        .background(theme.sectionBackgroundColor ?? theme.cardBackgroundColor ?? Color(uiColor: .secondarySystemBackground))
        .cornerRadius(16)
    }
    
    private var soundsGrid: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.availableSounds())
                .font(.headline)
            
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(viewModel.sounds) { sound in
                    let isAvailable = subscriptionManager.isSoundAvailable(sound.id)
                    SoundCard(
                        sound: sound,
                        isPlaying: viewModel.currentSound?.id == sound.id && viewModel.isPlaying,
                        isLocked: !isAvailable,
                        accentColor: theme.accentColor ?? .blue,
                        cardBackgroundColor: theme.cardBackgroundColor,
                        onTap: {
                            if isAvailable {
                                viewModel.playSound(sound)
                            } else {
                                showingPaywall = true
                            }
                        }
                    )
                }
            }
        }
    }
}

struct SoundCard: View {
    let sound: Sound
    let isPlaying: Bool
    let isLocked: Bool
    var accentColor: Color = .blue
    var cardBackgroundColor: Color?
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(iconBackgroundColor)
                        .frame(width: 60, height: 60)
                        .overlay(
                            Circle()
                                .stroke(iconBorderColor, lineWidth: 2)
                        )
                    
                    if isLocked {
                        Image(systemName: "lock.fill")
                            .font(.title2)
                            .foregroundColor(.gray)
                    } else {
                        Image(systemName: isPlaying ? "pause.fill" : sound.icon)
                            .font(.title2)
                            .foregroundColor(iconColor)
                    }
                }
                
                HStack(spacing: 4) {
                    Text(L10n.soundName(sound.id))
                        .font(.headline)
                        .foregroundColor(isLocked ? .gray : .primary)
                    
                    if isLocked {
                        Image(systemName: "crown.fill")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                }
                .multilineTextAlignment(.center)
                
                Text(L10n.soundDescription(sound.id))
                    .font(.caption)
                    .foregroundStyle(isLocked ? .gray : .secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding()
            .frame(maxWidth: .infinity)
            .frame(height: 180)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(cardFillColor)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(cardBorderColor, lineWidth: cardBorderWidth)
                    )
            )
            .opacity(isLocked ? 0.6 : 1.0)
        }
        .buttonStyle(.plain)
        .animation(nil, value: isPlaying)
    }
    
    private var iconColor: Color {
        isLocked ? .gray : accentColor
    }
    
    private var iconBorderColor: Color {
        isLocked ? Color.gray.opacity(0.3) : accentColor.opacity(0.5)
    }
    
    private var iconBackgroundColor: Color {
        isLocked ? Color.gray.opacity(0.1) : accentColor.opacity(0.1)
    }
    
    private var cardFillColor: Color {
        if isLocked {
            return Color.gray.opacity(0.05)
        }
        return (cardBackgroundColor ?? Color.white).opacity(0.5)
    }
    
    private var cardBorderColor: Color {
        if isLocked {
            return Color.gray.opacity(0.3)
        }
        return accentColor.opacity(isPlaying ? 0.8 : 0.5)
    }
    
    private var cardBorderWidth: CGFloat {
        isPlaying ? 2.5 : 1.5
    }
}

#Preview {
    SoundsView(viewModel: SoundsViewModel())
}


