//
//  MorseViewModel.swift
//  MorseTextify
//
//  Created by  Alexander Fedoseev on 06.12.2026.
//

import Foundation

final class MorseViewModel {
    // MARK: - Колбэки (вместо Combine)

    var onFullTextUpdate: ((String) -> Void)?
    var onMorseCodeUpdate: ((String) -> Void)?
    var onHighlightUpdate: ((Int?) -> Void)?
    var onStateUpdate: ((MorseUIState) -> Void)?

    struct MorseUIState {
        let isPlaying: Bool        // ▶️/⏸️ иконка
        let isPlayAllMode: Bool    // блокировка ввода (только при проигрывании всего)
        let canRewind: Bool        // ⏮️
        let canPrev: Bool          // ⬅️
        let canNext: Bool          // ➡️
        let hasText: Bool          // ⏹️ и ▶️ доступны
    }

    // MARK: - Состояние

    private let audioService = MorseAudioService()
    private let unitDuration: TimeInterval = 0.1
    private let interElementGap: TimeInterval
    private let interCharacterGap: TimeInterval
    private let interWordGap: TimeInterval

    private(set) var inputText: String = ""
    private(set) var currentIndex: Int? = nil

    private var isPlayingChar = false
    private var isPlayingAll = false

    private var inputQueue: [(char: Character, index: Int)] = []
    private var allQueue:   [(char: Character, index: Int)] = []
    private var playbackGeneration = 0

    private var isActive: Bool {
        return isPlayingChar || isPlayingAll || !inputQueue.isEmpty
    }

    init() {
        interElementGap   = unitDuration * 1
        interCharacterGap = unitDuration * 3
        interWordGap      = unitDuration * 7
    }

    // Публичный метод, чтобы ViewController мог забрать стартовое состояние
    func refreshState() { pushState() }

    // MARK: - Ввод текста

    func updateInput(_ text: String) {
        let oldChars = Array(inputText)
        let newChars = Array(text)
        inputText = text
        onFullTextUpdate?(text)

        if oldChars == newChars { return }

        // Поиск общего префикса и суффикса, чтобы найти реальную вставку/удаление
        var prefix = 0
        while prefix < min(oldChars.count, newChars.count),
              oldChars[prefix] == newChars[prefix] { prefix += 1 }

        var suffix = 0
        while suffix < min(oldChars.count - prefix, newChars.count - prefix),
              oldChars[oldChars.count - 1 - suffix] == newChars[newChars.count - 1 - suffix] {
            suffix += 1
        }

        let removedCount = oldChars.count - prefix - suffix
        let inserted = Array(newChars[prefix..<(newChars.count - suffix)])

        if inserted.isEmpty && removedCount > 0 {
            // Только удаление
            if let idx = currentIndex, idx >= newChars.count {
                currentIndex = newChars.isEmpty ? nil : newChars.count - 1
            }
            onHighlightUpdate?(currentIndex)
            updateMorseForCurrent()
            pushState()
            return
        }

        if isPlayingAll {
            // Во время «проиграть всё» редактирование блокируется на уровне ViewController,
            // но на всякий случай игнорируем.
            return
        }

        // Если сейчас тишина — переносим currentIndex на свежевведённый символ.
        // Если идёт проигрывание ввода — currentIndex двигается вместе со звуком,
        // а не «прыгает» на только что набранный символ.
        let wasActive = isActive
        if !wasActive && !inserted.isEmpty {
            currentIndex = prefix + inserted.count - 1
            onHighlightUpdate?(currentIndex)
        }

        for (offset, c) in inserted.enumerated() where MorseCodeModel.morse(for: c) != nil {
            inputQueue.append((c, prefix + offset))
        }

        processInputQueue()
        pushState()
    }

    // MARK: - Кнопки

    func togglePlayPause() {
        if isActive { pause() } else { playFromCurrent() }
    }

    func pause() {
        playbackGeneration += 1
        audioService.stop()
        isPlayingChar = false
        isPlayingAll = false
        inputQueue.removeAll()
        allQueue.removeAll()
        pushState()
    }

    func rewind() {
        guard let idx = currentIndex, idx > 0 else { return }
        if isActive { pause() }
        currentIndex = 0
        onHighlightUpdate?(0)
        updateMorseForCurrent()
        pushState()
    }

    func prevChar() {
        guard !isActive, let idx = currentIndex, idx > 0 else { return }
        currentIndex = idx - 1
        onHighlightUpdate?(currentIndex)
        updateMorseForCurrent()
        pushState()
    }

    func nextChar() {
        guard !isActive, let idx = currentIndex, idx < inputText.count - 1 else { return }
        currentIndex = idx + 1
        onHighlightUpdate?(currentIndex)
        updateMorseForCurrent()
        pushState()
    }

    func reset() {
        pause()
        inputText = ""
        currentIndex = nil
        onFullTextUpdate?("")
        onHighlightUpdate?(nil)
        onMorseCodeUpdate?("")
        pushState()
    }

    // MARK: - Проигрывание всего с текущей позиции

    private func playFromCurrent() {
        let startIdx: Int
        if let idx = currentIndex, idx < inputText.count {
            startIdx = idx
        } else if !inputText.isEmpty {
            startIdx = 0
            currentIndex = 0
            onHighlightUpdate?(0)
        } else {
            return
        }

        let chars = Array(inputText)
        allQueue = []
        for i in startIdx..<chars.count {
            let c = chars[i]
            if MorseCodeModel.morse(for: c) != nil || c == " " {
                allQueue.append((c, i))
            }
        }
        guard !allQueue.isEmpty else { return }

        isPlayingAll = true
        isPlayingChar = false
        pushState()
        processAllQueue()
    }

    // MARK: - Очередь ввода (по мере печатания)

    private func processInputQueue() {
        guard !isPlayingChar, !isPlayingAll else { return }
        guard !inputQueue.isEmpty else { pushState(); return }

        isPlayingChar = true
        let item = inputQueue.removeFirst()
        currentIndex = item.index
        onHighlightUpdate?(item.index)

        guard let morse = MorseCodeModel.morse(for: item.char) else {
            isPlayingChar = false
            processInputQueue()
            return
        }
        onMorseCodeUpdate?(morse)

        let gen = playbackGeneration
        playMorseSequence(morse) { [weak self] in
            guard let self = self, self.playbackGeneration == gen else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + self.interCharacterGap) {
                guard self.playbackGeneration == gen else { return }
                self.isPlayingChar = false
                if self.isPlayingAll {
                    self.processAllQueue()
                } else {
                    self.processInputQueue()
                    self.pushState()
                }
            }
        }
        pushState()
    }

    // MARK: - Очередь «проиграть всё»

    private func processAllQueue() {
        guard !isPlayingChar, isPlayingAll else { return }
        if allQueue.isEmpty {
            isPlayingAll = false
            pushState()
            return
        }
        let item = allQueue.removeFirst()
        currentIndex = item.index
        onHighlightUpdate?(item.index)

        if item.char == " " {
            isPlayingChar = true
            let gen = playbackGeneration
            DispatchQueue.main.asyncAfter(deadline: .now() + interWordGap) {
                guard self.playbackGeneration == gen else { return }
                self.isPlayingChar = false
                if self.isPlayingAll { self.processAllQueue() }
            }
            return
        }

        guard let morse = MorseCodeModel.morse(for: item.char) else {
            processAllQueue()
            return
        }
        isPlayingChar = true
        onMorseCodeUpdate?(morse)

        let gen = playbackGeneration
        playMorseSequence(morse) { [weak self] in
            guard let self = self, self.playbackGeneration == gen else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + self.interCharacterGap) {
                guard self.playbackGeneration == gen else { return }
                self.isPlayingChar = false
                if self.isPlayingAll { self.processAllQueue() }
            }
        }
    }

    // MARK: - Звук

    private func playMorseSequence(_ morse: String, completion: (() -> Void)? = nil) {
        let gen = playbackGeneration
        var elements = Array(morse)

        func playNext() {
            guard playbackGeneration == gen else { return }
            if elements.isEmpty { completion?(); return }

            let element = elements.removeFirst()
            let duration = element == "." ? unitDuration : unitDuration * 3
            audioService.playTone(duration: duration)

            let wait = elements.isEmpty ? duration : duration + interElementGap
            DispatchQueue.main.asyncAfter(deadline: .now() + wait) { playNext() }
        }
        playNext()
    }

    // MARK: - Помощники

    private func updateMorseForCurrent() {
        guard let idx = currentIndex, idx < inputText.count else {
            onMorseCodeUpdate?("")
            return
        }
        let c = Array(inputText)[idx]
        onMorseCodeUpdate?(MorseCodeModel.morse(for: c) ?? "")
    }

    private func pushState() {
        let playing = isActive
        let idx = currentIndex ?? 0
        let hasText = !inputText.isEmpty

        onStateUpdate?(MorseUIState(
            isPlaying: playing,
            isPlayAllMode: isPlayingAll,
            canRewind: idx > 0,
            canPrev: !playing && idx > 0,
            canNext: !playing && hasText && idx < inputText.count - 1,
            hasText: hasText
        ))
    }
}
