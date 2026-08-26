import Foundation
import AVFoundation

@MainActor
final class SoundsViewModel: ObservableObject {
    private static let fileNameForSoundId: [String: String] = [
        "forest": "Forest",
        "stream": "Stream",
        "thunder": "ThunderstormRain",
        "ocean": "Waves",
        "wind": "Wind",
        "waterfall": "Waterfall",
        "whitenoise": "WhiteNoise",
        "rain": "rain",
        "fire": "Campfire"
    ]
    
    @Published var isPlaying: Bool = false
    @Published var currentSound: Sound?
    @Published var volume: Double = 0.5
    
    private var audioPlayer: AVAudioPlayer?
    private var audioEngine: AVAudioEngine?
    private var binauralPlayerNode: AVAudioPlayerNode?
    private var binauralMixerNode: AVAudioMixerNode?
    private var binauralBuffer: AVAudioPCMBuffer?
    
    let sounds: [Sound] = [
        Sound(id: "whitenoise", name: "White Noise", icon: "waveform", description: ""),
        Sound(id: "rain", name: "Rain", icon: "cloud.rain.fill", description: ""),
        Sound(id: "ocean", name: "Ocean Waves", icon: "water.waves", description: ""),
        Sound(id: "forest", name: "Forest", icon: "tree.fill", description: ""),
        Sound(id: "thunder", name: "Thunderstorm", icon: "cloud.bolt.rain.fill", description: ""),
        Sound(id: "fire", name: "Fireplace", icon: "flame.fill", description: ""),
        Sound(id: "wind", name: "Wind", icon: "wind", description: ""),
        Sound(id: "stream", name: "Stream", icon: "drop.fill", description: ""),
        Sound(id: "waterfall", name: "Waterfall", icon: "water.waves", description: ""),
        Sound(id: "binaural40hz", name: "Binaural 40 Hz (Gamma)", icon: "brain.head.profile", description: "Focus and memory. Headphones recommended."),
        Sound(id: "binaural10hz", name: "Binaural 10 Hz (Alpha)", icon: "brain", description: "Relaxation and calm. Headphones recommended."),
        Sound(id: "binaural6hz", name: "Binaural 6 Hz (Theta)", icon: "leaf.fill", description: "Meditation and creativity. Headphones recommended."),
        Sound(id: "binaural2hz", name: "Binaural 2 Hz (Delta)", icon: "moon.zzz.fill", description: "Deep sleep. Headphones recommended.")
    ]
    
    func playSound(_ sound: Sound) {
        if currentSound?.id == sound.id && isPlaying {
            stopSound()
            return
        }
        if currentSound?.id == sound.id && !isPlaying {
            resumeSound()
            return
        }
        
        stopSound()
        currentSound = sound
        
        var audioURL: URL?
        let resourceName = Self.fileNameForSoundId[sound.id] ?? sound.id
        
        for (name, ext) in [(resourceName, "mp3"), (resourceName, "wav"), (resourceName, "m4a")] {
            if let url = Bundle.main.url(forResource: name, withExtension: ext) {
                audioURL = url
                break
            }
        }
        if audioURL == nil, resourceName != sound.id {
            for ext in ["mp3", "wav", "m4a"] {
                if let url = Bundle.main.url(forResource: sound.id, withExtension: ext) {
                    audioURL = url
                    break
                }
            }
        }
        
        if let url = audioURL {
            playFromFile(url: url)
        } else if sound.id.hasPrefix("binaural") {
            playBinauralSound(sound)
        } else {
            playGeneratedSound(sound)
        }
        
        isPlaying = true
    }
    
    func pauseSound() {
        audioPlayer?.pause()
        binauralPlayerNode?.pause()
        isPlaying = false
    }
    
    func resumeSound() {
        if audioPlayer != nil {
            audioPlayer?.play()
            isPlaying = true
        } else if binauralPlayerNode != nil {
            binauralPlayerNode?.play()
            isPlaying = true
        } else if let sound = currentSound, sound.id.hasPrefix("binaural") {
            playBinauralSound(sound)
        }
    }
    
    func stopSound() {
        audioPlayer?.stop()
        audioPlayer = nil
        binauralPlayerNode?.stop()
        audioEngine?.stop()
        audioEngine = nil
        binauralPlayerNode = nil
        binauralMixerNode = nil
        binauralBuffer = nil
        isPlaying = false
    }

    func dismissNowPlaying() {
        stopSound()
        currentSound = nil
    }
    
    func updateVolume(_ newVolume: Double) {
        volume = newVolume
        audioPlayer?.volume = Float(newVolume)
        binauralMixerNode?.outputVolume = Float(newVolume)
    }
    
    private func playFromFile(url: URL) {
        do {
            try configurePlaybackSession()
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.numberOfLoops = -1 // Loop indefinitely
            audioPlayer?.volume = Float(volume)
            audioPlayer?.prepareToPlay()
            audioPlayer?.play()
        } catch {
            print("Failed to play audio file: \(error)")
            if let sound = currentSound {
                if sound.id.hasPrefix("binaural") { playBinauralSound(sound) }
                else { playGeneratedSound(sound) }
            }
        }
    }
    
    private func playBinauralSound(_ sound: Sound) {
        let sampleRate = 44100.0
        let duration = 5.0
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        let carrierHz = 200.0
        let beatHz: Double
        switch sound.id {
        case "binaural40hz": beatHz = 40
        case "binaural10hz": beatHz = 10
        case "binaural6hz": beatHz = 6
        case "binaural2hz": beatHz = 2
        default: beatHz = 40
        }
        let leftHz = carrierHz
        let rightHz = carrierHz + beatHz
        let amplitude: Float = 0.35
        
        let monoFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        guard let monoBuffer = AVAudioPCMBuffer(pcmFormat: monoFormat, frameCapacity: frameCount) else { return }
        monoBuffer.frameLength = frameCount
        guard let monoData = monoBuffer.floatChannelData?[0] else { return }
        
        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            let left = amplitude * Float(sin(2.0 * .pi * leftHz * t))
            let right = amplitude * Float(sin(2.0 * .pi * rightHz * t))
            monoData[i] = (left + right) * 0.5
        }
        playBinauralWithEngine(buffer: monoBuffer)
    }
    
    private func playBinauralWithEngine(buffer: AVAudioPCMBuffer) {
        playBufferWithEngine(buffer: buffer)
    }
    
    private func playBufferWithEngine(buffer: AVAudioPCMBuffer) {
        do {
            try configurePlaybackSession()
        } catch {
            print("AVAudioSession setup failed: \(error)")
            return
        }
        let engine = AVAudioEngine()
        let playerNode = AVAudioPlayerNode()
        let mixerNode = AVAudioMixerNode()
        engine.attach(playerNode)
        engine.attach(mixerNode)
        guard let format = buffer.format as AVAudioFormat? else { return }
        engine.connect(playerNode, to: mixerNode, format: format)
        engine.connect(mixerNode, to: engine.mainMixerNode, format: format)
        do {
            try engine.start()
        } catch {
            print("AVAudioEngine start failed: \(error)")
            return
        }
        audioEngine = engine
        binauralPlayerNode = playerNode
        binauralMixerNode = mixerNode
        binauralBuffer = buffer
        mixerNode.outputVolume = Float(volume)
        playerNode.scheduleBuffer(buffer, at: nil, options: .loops)
        playerNode.play()
    }
    
    private func playGeneratedSound(_ sound: Sound) {
        // Fallback: use the old generated sound approach
        let sampleRate = 44100.0
        let duration = 5.0
        
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }
        buffer.frameLength = frameCount
        
        guard let channelData = buffer.floatChannelData else { return }
        let data = channelData[0]
        
        switch sound.id {
        case "whitenoise": generateWhiteNoise(data: data, frameCount: Int(frameCount))
        case "rain": generateRain(data: data, frameCount: Int(frameCount), sampleRate: sampleRate)
        case "ocean": generateOcean(data: data, frameCount: Int(frameCount), sampleRate: sampleRate)
        case "forest": generateForest(data: data, frameCount: Int(frameCount), sampleRate: sampleRate)
        case "thunder": generateThunder(data: data, frameCount: Int(frameCount), sampleRate: sampleRate)
        case "fire": generateFire(data: data, frameCount: Int(frameCount))
        case "wind": generateWind(data: data, frameCount: Int(frameCount), sampleRate: sampleRate)
        case "stream", "waterfall": generateStream(data: data, frameCount: Int(frameCount), sampleRate: sampleRate)
        default: generateWhiteNoise(data: data, frameCount: Int(frameCount))
        }
        
        playBufferWithEngine(buffer: buffer)
    }
    
    
    private func configurePlaybackSession() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .default, options: [])
        try session.setActive(true)
    }
    
    private func generateWhiteNoise(data: UnsafeMutablePointer<Float>, frameCount: Int) {
        generatePinkNoise(data: data, frameCount: frameCount)
    }
    
    /// Pink noise (1/f spectrum) – softer and warmer than white noise, commonly used for relaxation.
    /// Gardner-style algorithm with multiple low-pass bands to approximate 1/f rolloff.
    private func generatePinkNoise(data: UnsafeMutablePointer<Float>, frameCount: Int) {
        var b0: Float = 0, b1: Float = 0, b2: Float = 0, b3: Float = 0, b4: Float = 0
        let amplitude: Float = 0.22
        
        for i in 0..<frameCount {
            let white = Float.random(in: -1...1)
            b0 = 0.99886 * b0 + white * 0.0555179
            b1 = 0.99332 * b1 + white * 0.0750759
            b2 = 0.96900 * b2 + white * 0.1538520
            b3 = 0.86650 * b3 + white * 0.3104856
            b4 = 0.55000 * b4 + white * 0.5329522
            data[i] = (b0 + b1 + b2 + b3 + b4) * amplitude
        }
    }
    
    private func generateRain(data: UnsafeMutablePointer<Float>, frameCount: Int, sampleRate: Double) {
        for i in 0..<frameCount {
            // Multiple layers of filtered noise for realistic rain
            let highFreqNoise = Float.random(in: -0.15...0.15)
            let midFreqNoise = Float.random(in: -0.1...0.1) * 0.7
            let lowRumble = sin(2.0 * .pi * 80.0 * Double(i) / sampleRate) * 0.05
            
            // Add some variation
            let variation = sin(2.0 * .pi * 0.2 * Double(i) / sampleRate)
            data[i] = (highFreqNoise + midFreqNoise + Float(lowRumble)) * Float(0.8 + variation * 0.2)
        }
    }
    
    private func generateOcean(data: UnsafeMutablePointer<Float>, frameCount: Int, sampleRate: Double) {
        for i in 0..<frameCount {
            // Slow wave motion
            let mainWave = sin(2.0 * .pi * 0.4 * Double(i) / sampleRate)
            let secondWave = sin(2.0 * .pi * 0.27 * Double(i) / sampleRate)
            
            // White noise filtered to low frequencies for water texture
            let waterTexture = Float.random(in: -0.08...0.08)
            let lowNoise = sin(2.0 * .pi * 120.0 * Double(i) / sampleRate) * Double(waterTexture)
            
            // Combine with amplitude modulation
            let amplitude = 0.25 * (mainWave * 0.6 + secondWave * 0.4 + 1.0)
            data[i] = Float(amplitude * (mainWave * 0.3 + secondWave * 0.2 + lowNoise))
        }
    }
    
    private func generateForest(data: UnsafeMutablePointer<Float>, frameCount: Int, sampleRate: Double) {
        for i in 0..<frameCount {
            // Gentle rustling leaves (filtered pink noise)
            let rustle = Float.random(in: -0.12...0.12) * 0.8
            
            // Occasional bird chirps (use modulo to create gaps)
            let birdChance = Float.random(in: 0...1)
            let bird = birdChance < 0.02 ? 
                sin(2.0 * .pi * Double.random(in: 2000...3500) * Double(i % 4410) / sampleRate) * 0.15 : 0.0
            
            // Distant ambient wind
            let wind = sin(2.0 * .pi * 0.15 * Double(i) / sampleRate) * 0.08
            
            data[i] = rustle + Float(bird) + Float(wind)
        }
    }
    
    private func generateThunder(data: UnsafeMutablePointer<Float>, frameCount: Int, sampleRate: Double) {
        for i in 0..<frameCount {
            // Deep rumbling bass
            let rumble1 = sin(2.0 * .pi * 45.0 * Double(i) / sampleRate) * 0.15
            let rumble2 = sin(2.0 * .pi * 67.0 * Double(i) / sampleRate) * 0.1
            
            // Occasional thunder crack
            let thunderChance = Float.random(in: 0...1)
            let thunder = thunderChance < 0.005 ? Float.random(in: -0.4...0.4) : 0.0
            
            // Heavy rain background
            let rain = Float.random(in: -0.18...0.18) * 0.9
            
            data[i] = Float(rumble1 + rumble2) + rain + thunder
        }
    }
    
    private func generateFire(data: UnsafeMutablePointer<Float>, frameCount: Int) {
        for i in 0..<frameCount {
            // Continuous low-level crackling
            let baseCrackle = Float.random(in: -0.12...0.12) * 0.7
            
            // Random pops and snaps
            let popChance = Float.random(in: 0...1)
            let pop = popChance < 0.03 ? Float.random(in: -0.35...0.35) : 0.0
            
            // Low frequency burning sound
            let burn = Float.random(in: -0.08...0.08) * 0.5
            
            data[i] = baseCrackle + pop + burn
        }
    }
    
    private func generateWind(data: UnsafeMutablePointer<Float>, frameCount: Int, sampleRate: Double) {
        for i in 0..<frameCount {
            // Multiple frequency components for realistic wind
            let lowWind = sin(2.0 * .pi * 65.0 * Double(i) / sampleRate) * 0.15
            let midWind = sin(2.0 * .pi * 180.0 * Double(i) / sampleRate) * 0.1
            
            // Filtered noise for air movement
            let airNoise = Float.random(in: -0.12...0.12) * 0.8
            
            // Slow variation in intensity
            let variation = sin(2.0 * .pi * 0.25 * Double(i) / sampleRate)
            let amplitude = 0.7 + variation * 0.3
            
            data[i] = Float((lowWind + midWind) * amplitude) + airNoise * Float(amplitude)
        }
    }
    
    private func generateStream(data: UnsafeMutablePointer<Float>, frameCount: Int, sampleRate: Double) {
        for i in 0..<frameCount {
            // Multiple water frequencies
            let flow1 = sin(2.0 * .pi * 220.0 * Double(i) / sampleRate) * 0.12
            let flow2 = sin(2.0 * .pi * 340.0 * Double(i) / sampleRate) * 0.08
            let flow3 = sin(2.0 * .pi * 480.0 * Double(i) / sampleRate) * 0.05
            
            // Water texture (high-mid frequency noise)
            let waterNoise = Float.random(in: -0.14...0.14)
            
            // Occasional bubble/splash
            let bubbleChance = Float.random(in: 0...1)
            let bubble = bubbleChance < 0.02 ? Float.random(in: -0.2...0.2) : 0.0
            
            data[i] = Float(flow1 + flow2 + flow3) + waterNoise * 0.8 + bubble
        }
    }
}

struct Sound: Identifiable {
    let id: String
    let name: String
    let icon: String
    let description: String
}


