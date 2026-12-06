//
//  MorseAudioService.swift
//  MorseTextify
//
//  Created by  Alexander Fedoseev on 06.12.2026.
//

import AVFoundation

final class MorseAudioService {
    private let audioEngine = AVAudioEngine()
    private let playerNode = AVAudioPlayerNode()
    private let sampleRate: Double = 44_100
    private let frequency: Double = 800.0
    private let amplitude: Float = 0.5
    private var isReady = false

    /// Отключение звука внутри приложения (пользовательская кнопка 🔇)
    var isMuted: Bool = false

    init() {
        setupAudioSession()
        setupEngine()
    }

    private func setupAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Audio session error: \(error)")
        }
    }

    private func setupEngine() {
        audioEngine.attach(playerNode)
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)
        audioEngine.connect(playerNode, to: audioEngine.mainMixerNode, format: format)
        do {
            try audioEngine.start()
            isReady = true
        } catch {
            print("Audio engine start error: \(error)")
        }
    }

    func playTone(duration: TimeInterval) {
        // Если внутри приложения включён mute — тихо выходим
        guard isReady, !isMuted else { return }

        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }
        buffer.frameLength = frameCount
        let samples = buffer.floatChannelData![0]

        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            samples[i] = amplitude * Float(sin(2.0 * .pi * frequency * t))
        }

        playerNode.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        if !playerNode.isPlaying {
            playerNode.play()
        }
    }

    func stop() {
        playerNode.stop()
        if isReady {
            playerNode.play()
        }
    }
}
