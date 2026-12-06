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
    private let frequency: Double = 800.0   // стандартная частота для морзе
    private let amplitude: Float = 0.5
    private var isReady = false

    init() {
        setupAudioSession()
        setupEngine()
    }

    private func setupAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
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

    /// Проигрывает тон заданной длительности.
    func playTone(duration: TimeInterval) {
        guard isReady else { return }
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
        // После stop() плеер нужно снова запустить при следующем playTone
        if isReady {
            playerNode.play()
        }
    }
}
