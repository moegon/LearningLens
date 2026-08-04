import AVFoundation
import Foundation

/// Locally synthesized metronome clicks. Playback only — never records microphone audio.
@MainActor
public final class BeatCuePlayer {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var highClick: AVAudioPCMBuffer?
    private var lowClick: AVAudioPCMBuffer?
    private var isReady = false

    public init() {
        configure()
    }

    public func playBeat(accent: Bool = true) {
        guard isReady else { return }
        let buffer = accent ? highClick : lowClick
        guard let buffer else { return }
        if !engine.isRunning {
            try? engine.start()
        }
        if !player.isPlaying {
            player.play()
        }
        player.scheduleBuffer(buffer, completionHandler: nil)
    }

    public func stop() {
        player.stop()
        engine.stop()
    }

    private func configure() {
        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        // Playback so timing cues are audible even with the hardware mute switch on.
        // No microphone access; tones are synthesized on-device only.
        try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
        #endif

        let format = AVAudioFormat(standardFormatWithSampleRate: 22_050, channels: 1)!
        highClick = Self.makeClick(frequency: 880, duration: 0.09, format: format, gain: 0.55)
        lowClick = Self.makeClick(frequency: 523, duration: 0.08, format: format, gain: 0.4)

        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = 1
        do {
            try engine.start()
            player.play()
            isReady = true
        } catch {
            isReady = false
        }
    }

    private static func makeClick(
        frequency: Double,
        duration: Double,
        format: AVAudioFormat,
        gain: Float
    ) -> AVAudioPCMBuffer? {
        let sampleRate = format.sampleRate
        let frameCount = AVAudioFrameCount(duration * sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else {
            return nil
        }
        buffer.frameLength = frameCount
        guard let channel = buffer.floatChannelData?[0] else { return nil }
        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            let envelope = Float(exp(-t * 28))
            channel[i] = sin(Float(2 * Double.pi * frequency * t)) * envelope * gain
        }
        return buffer
    }
}
