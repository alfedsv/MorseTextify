//
//  ViewController.swift
//  MorseTextify
//
//  Created by  Alexander Fedoseev on 06.12.2026.
//

import UIKit

final class ViewController: UIViewController {

    private let viewModel = MorseViewModel()
    private var currentHighlight: Int?

    override var preferredStatusBarStyle: UIStatusBarStyle { .darkContent }

    private let symbolConfig = UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold)

    // MARK: - UI

    private lazy var muteButton: UIButton = {
        let b = UIButton(type: .system)
        b.setImage(UIImage(systemName: "speaker.wave.2.fill", withConfiguration: symbolConfig),
                   for: .normal)
        b.tintColor = Theme.accent
        b.backgroundColor = Theme.paperInset
        b.layer.borderWidth = 1
        b.layer.borderColor = Theme.border.cgColor
        b.layer.cornerRadius = 15
        b.translatesAutoresizingMaskIntoConstraints = false
        b.accessibilityLabel = String(localized: "mute_button_mute",
                                      comment: "Accessibility label for mute button when sound is on")
        return b
    }()

    private let helpButton: UIButton = {
        let b = UIButton(type: .system)
        b.setTitle("?", for: .normal)
        b.titleLabel?.font = Theme.bodyBold(18)
        b.setTitleColor(Theme.accent, for: .normal)
        b.layer.borderWidth = 1
        b.layer.borderColor = Theme.border.cgColor
        b.layer.cornerRadius = 15
        b.backgroundColor = Theme.paperInset
        b.translatesAutoresizingMaskIntoConstraints = false
        b.accessibilityLabel = String(localized: "help_button_accessibility",
                                      comment: "Accessibility label for the '?' button")
        return b
    }()

    private let fullTextView: UITextView = {
        let tv = UITextView()
        tv.isEditable = false
        tv.isSelectable = false
        tv.isScrollEnabled = true
        tv.backgroundColor = .clear
        tv.textContainerInset = UIEdgeInsets(top: 8, left: 0, bottom: 8, right: 0)
        tv.textContainer.lineFragmentPadding = 0
        tv.translatesAutoresizingMaskIntoConstraints = false
        tv.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        return tv
    }()

    private let morseCodeLabel: UILabel = {
        let label = UILabel()
        label.font = Theme.morse(36)
        label.textAlignment = .center
        label.textColor = Theme.accent
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let inputTextView: UITextView = {
        let tv = UITextView()
        tv.font = Theme.body(20)
        tv.textColor = Theme.ink
        tv.tintColor = Theme.accent
        tv.backgroundColor = Theme.paperInset
        tv.layer.borderColor = Theme.border.cgColor
        tv.layer.borderWidth = 1
        tv.layer.cornerRadius = 8
        tv.textContainerInset = UIEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)
        tv.textContainer.lineFragmentPadding = 0
        tv.autocapitalizationType = .allCharacters
        tv.isScrollEnabled = false
        tv.returnKeyType = .done
        tv.translatesAutoresizingMaskIntoConstraints = false
        return tv
    }()

    private let placeholderLabel: UILabel = {
        let label = UILabel()
        label.text = String(localized: "input_placeholder")
        label.font = Theme.body(20)
        label.textColor = Theme.placeholder
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let rewindButton    = ViewController.makeButton("⏮️", size: 44)
    private let prevButton      = ViewController.makeButton("⬅️", size: 44)
    private let playPauseButton = ViewController.makeButton("▶️", size: 64)
    private let nextButton      = ViewController.makeButton("➡️", size: 44)
    private let resetButton     = ViewController.makeButton("⏹️", size: 44)

    private var inputHeightConstraint: NSLayoutConstraint!
    private let inputMinHeight: CGFloat = 44
    private let inputMaxHeight: CGFloat = 150

    private static func makeButton(_ title: String, size: CGFloat) -> UIButton {
        let b = UIButton(type: .system)
        b.setTitle(title, for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: size * 0.75)
        b.translatesAutoresizingMaskIntoConstraints = false
        b.widthAnchor.constraint(equalToConstant: size).isActive = true
        b.heightAnchor.constraint(equalToConstant: size).isActive = true
        return b
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        setupUI()
        bindViewModel()

        inputTextView.delegate = self
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        viewModel.refreshState()
    }

    // MARK: - UI

    private func setupUI() {
        view.addSubview(muteButton)
        view.addSubview(helpButton)
        view.addSubview(fullTextView)
        view.addSubview(morseCodeLabel)
        view.addSubview(inputTextView)
        inputTextView.addSubview(placeholderLabel)

        let buttonStack = UIStackView(arrangedSubviews: [
            rewindButton, prevButton, playPauseButton, nextButton, resetButton
        ])
        buttonStack.axis = .horizontal
        buttonStack.alignment = .center
        buttonStack.distribution = .fill
        buttonStack.spacing = 8
        buttonStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(buttonStack)

        inputHeightConstraint = inputTextView.heightAnchor.constraint(equalToConstant: inputMinHeight)

        NSLayoutConstraint.activate([
            muteButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 6),
            muteButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            muteButton.widthAnchor.constraint(equalToConstant: 30),
            muteButton.heightAnchor.constraint(equalToConstant: 30),

            helpButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 6),
            helpButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            helpButton.widthAnchor.constraint(equalToConstant: 30),
            helpButton.heightAnchor.constraint(equalToConstant: 30),

            fullTextView.topAnchor.constraint(equalTo: helpButton.bottomAnchor, constant: 6),
            fullTextView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            fullTextView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            fullTextView.bottomAnchor.constraint(equalTo: morseCodeLabel.topAnchor, constant: -16),

            morseCodeLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            morseCodeLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            morseCodeLabel.heightAnchor.constraint(equalToConstant: 44),
            morseCodeLabel.bottomAnchor.constraint(equalTo: buttonStack.topAnchor, constant: -16),

            buttonStack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            buttonStack.bottomAnchor.constraint(equalTo: inputTextView.topAnchor, constant: -16),
            buttonStack.heightAnchor.constraint(equalToConstant: 64),

            inputTextView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            inputTextView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            inputHeightConstraint,
            inputTextView.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor, constant: -8),

            placeholderLabel.topAnchor.constraint(equalTo: inputTextView.topAnchor, constant: 8),
            placeholderLabel.leadingAnchor.constraint(equalTo: inputTextView.leadingAnchor, constant: 8),
            placeholderLabel.trailingAnchor.constraint(lessThanOrEqualTo: inputTextView.trailingAnchor, constant: -8)
        ])

        rewindButton.addTarget(self,    action: #selector(rewindTapped),    for: .touchUpInside)
        prevButton.addTarget(self,      action: #selector(prevTapped),      for: .touchUpInside)
        playPauseButton.addTarget(self, action: #selector(playPauseTapped), for: .touchUpInside)
        nextButton.addTarget(self,      action: #selector(nextTapped),      for: .touchUpInside)
        resetButton.addTarget(self,     action: #selector(resetTapped),     for: .touchUpInside)
        helpButton.addTarget(self,      action: #selector(helpTapped),      for: .touchUpInside)
        muteButton.addTarget(self,      action: #selector(muteTapped),      for: .touchUpInside)
    }

    // MARK: - Привязка

    private func bindViewModel() {
        viewModel.onFullTextUpdate = { [weak self] text in
            guard let self = self else { return }
            self.updateFullText(text, highlight: self.currentHighlight)
        }
        viewModel.onMorseCodeUpdate = { [weak self] morse in
            self?.morseCodeLabel.text = morse
        }
        viewModel.onHighlightUpdate = { [weak self] index in
            guard let self = self else { return }
            self.currentHighlight = index
            self.updateFullText(self.viewModel.inputText, highlight: index)
        }
        viewModel.onStateUpdate = { [weak self] state in
            guard let self = self else { return }
            self.playPauseButton.setTitle(state.isPlaying ? "⏸️" : "▶️", for: .normal)
            self.rewindButton.isEnabled    = state.canRewind
            self.prevButton.isEnabled      = state.canPrev
            self.nextButton.isEnabled      = state.canNext
            self.playPauseButton.isEnabled = state.hasText
            self.resetButton.isEnabled     = state.hasText

            let dim: CGFloat = 0.3
            self.rewindButton.alpha    = state.canRewind ? 1 : dim
            self.prevButton.alpha      = state.canPrev   ? 1 : dim
            self.nextButton.alpha      = state.canNext   ? 1 : dim
            self.playPauseButton.alpha = state.hasText   ? 1 : dim
            self.resetButton.alpha     = state.hasText   ? 1 : dim

            // ВАЖНО: не трогаем isEditable/isSelectable — иначе клавиатура скрывается.

            let iconName = state.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill"
            self.muteButton.setImage(
                UIImage(systemName: iconName, withConfiguration: self.symbolConfig),
                for: .normal
            )
            self.muteButton.accessibilityLabel = state.isMuted
                ? String(localized: "mute_button_unmute",
                         comment: "Accessibility label for mute button when sound is off")
                : String(localized: "mute_button_mute",
                         comment: "Accessibility label for mute button when sound is on")
        }
    }

    // MARK: - Отображение с подсветкой

    private func updateFullText(_ text: String, highlight: Int?) {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center

        let baseAttrs: [NSAttributedString.Key: Any] = [
            .font: Theme.bodyBold(22),
            .foregroundColor: Theme.ink,
            .paragraphStyle: paragraph
        ]
        let attributed = NSMutableAttributedString(string: text, attributes: baseAttrs)

        if let index = highlight, index >= 0, index < text.count {
            let range = NSRange(location: index, length: 1)
            attributed.addAttributes([
                .backgroundColor: Theme.highlight,
                .foregroundColor: Theme.ink
            ], range: range)
        }

        fullTextView.attributedText = attributed

        if let index = highlight, index >= 0, index < text.count {
            fullTextView.scrollRangeToVisible(NSRange(location: index, length: 1))
        } else if !text.isEmpty {
            fullTextView.scrollRangeToVisible(NSRange(location: text.count - 1, length: 1))
        }
    }

    // MARK: - Действия

    @objc private func rewindTapped()    { viewModel.rewind() }
    @objc private func prevTapped()      { viewModel.prevChar() }
    @objc private func playPauseTapped() { viewModel.togglePlayPause() }
    @objc private func nextTapped()      { viewModel.nextChar() }
    @objc private func muteTapped()      { viewModel.toggleMute() }

    @objc private func resetTapped() {
        guard !viewModel.inputText.isEmpty else { return }

        let alert = UIAlertController(
            title: String(localized: "alert_clear_title",
                          comment: "Title of the clear-confirmation alert"),
            message: String(localized: "alert_clear_message",
                            comment: "Message of the clear-confirmation alert"),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(
            title: String(localized: "alert_cancel",
                          comment: "Cancel button in the clear-confirmation alert"),
            style: .cancel
        ))
        alert.addAction(UIAlertAction(
            title: String(localized: "alert_clear_confirm",
                          comment: "Destructive button in the clear-confirmation alert"),
            style: .destructive
        ) { [weak self] _ in
            guard let self = self else { return }
            self.viewModel.reset()
            self.currentHighlight = nil
            self.inputTextView.text = ""
            self.placeholderLabel.isHidden = false
            self.updateInputHeight()
        })
        present(alert, animated: true)
    }

    @objc private func helpTapped() {
        let helpVC = HelpViewController()
        let nav = UINavigationController(rootViewController: helpVC)
        present(nav, animated: true)
    }

    // MARK: - Автовысота

    private func updateInputHeight() {
        let size = inputTextView.sizeThatFits(
            CGSize(width: inputTextView.bounds.width, height: .greatestFiniteMagnitude)
        )
        let target = min(max(size.height, inputMinHeight), inputMaxHeight)
        inputTextView.isScrollEnabled = size.height > inputMaxHeight

        if abs(inputHeightConstraint.constant - target) > 0.5 {
            inputHeightConstraint.constant = target
            UIView.animate(withDuration: 0.15) { self.view.layoutIfNeeded() }
        }
    }
}

// MARK: - UITextViewDelegate

extension ViewController: UITextViewDelegate {
    func textViewDidChange(_ textView: UITextView) {
        guard textView == inputTextView else { return }
        viewModel.updateInput(textView.text ?? "")
        updateInputHeight()
        placeholderLabel.isHidden = !textView.text.isEmpty
    }

    func textView(_ textView: UITextView,
                  shouldChangeTextIn range: NSRange,
                  replacementText text: String) -> Bool {
        guard textView == inputTextView else { return true }

        // Return закрывает клавиатуру (единственный способ её спрятать)
        if text == "\n" {
            textView.resignFirstResponder()
            return false
        }

        // Во время «проиграть всё» ввод блокируется — но клавиатура остаётся открытой
        if viewModel.isPlayingAllMode {
            return false
        }

        // Вычисляем текст, который получится после вставки
        let current = textView.text as NSString
        let proposed = current.replacingCharacters(in: range, with: text)

        // Запрет ведущих пробелов
        if proposed.hasPrefix(" ") {
            return false
        }

        // Запрет более двух пробелов подряд
        if proposed.contains("   ") {
            return false
        }

        return true
    }
}
