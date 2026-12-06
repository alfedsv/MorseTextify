//
//  HelpViewController.swift
//  MorseTextify
//
//  Created by  Alexander Fedoseev on 06.12.2026.
//

import UIKit

final class HelpViewController: UIViewController {
    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    override var preferredStatusBarStyle: UIStatusBarStyle { .darkContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        title = String(localized: "help_title")

        // Навигационная панель в стиле эпохи
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = Theme.paperInset
        appearance.titleTextAttributes = [
            .foregroundColor: Theme.ink,
            .font: Theme.bodyBold(17)
        ]
        navigationController?.navigationBar.standardAppearance = appearance
        navigationController?.navigationBar.scrollEdgeAppearance = appearance
        navigationController?.navigationBar.tintColor = Theme.accent

        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .done,
            target: self,
            action: #selector(dismissSelf)
        )
        setupUI()
        buildContent()
    }

    @objc private func dismissSelf() {
        dismiss(animated: true)
    }

    // MARK: - UI

    private func setupUI() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        contentStack.axis = .vertical
        contentStack.spacing = 20
        contentStack.alignment = .fill
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 16),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 20),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -20),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -24),
            contentStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -40)
        ])
    }

    // MARK: - Content

    private func buildContent() {
        addParagraph(String(localized: "help_description",
                            comment: "Introductory paragraph about Morse code"))

        addSection(
            title: String(localized: "help_section_latin"),
            entries: entries(from: "ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        )
        addSection(
            title: String(localized: "help_section_cyrillic"),
            entries: entries(from: "АБВГДЕЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ")
        )
        addSection(
            title: String(localized: "help_section_digits"),
            entries: entries(from: "0123456789")
        )
        addSection(
            title: String(localized: "help_section_punctuation"),
            entries: punctuationEntries()
        )

        let timing: [(String, String)] = [
            ("", String(localized: "help_timing_dot")),
            ("", String(localized: "help_timing_dash")),
            ("", String(localized: "help_timing_elements")),
            ("", String(localized: "help_timing_chars")),
            ("", String(localized: "help_timing_words"))
        ]
        addSection(
            title: String(localized: "help_section_timing"),
            entries: timing,
            twoColumns: false
        )
    }

    private func entries(from chars: String) -> [(String, String)] {
        chars.compactMap { c in
            guard let code = MorseCodeModel.morse(for: c) else { return nil }
            return (String(c), prettyMorse(code))
        }
    }

    private func punctuationEntries() -> [(String, String)] {
        let symbols: [Character] = [".", ",", "?", "!", "/", "(", ")", ":", ";", "=", "+", "-", "_", "\"", "$", "@", "&", "'"]
        return symbols.compactMap { c in
            guard let code = MorseCodeModel.morse(for: c) else { return nil }
            return (String(c), prettyMorse(code))
        }
    }

    private func prettyMorse(_ code: String) -> String {
        code.map { $0 == "." ? "·" : "—" }.joined(separator: " ")
    }

    // MARK: - Строители секций

    private func addParagraph(_ text: String) {
        let label = UILabel()
        label.text = text
        label.font = Theme.body(15)
        label.textColor = Theme.inkSubtle
        label.numberOfLines = 0
        contentStack.addArrangedSubview(label)
    }

    private func addSection(title: String, entries: [(String, String)], twoColumns: Bool = true) {
        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = Theme.bodyBold(18)
        titleLabel.textColor = Theme.accent
        contentStack.addArrangedSubview(titleLabel)

        if twoColumns {
            contentStack.addArrangedSubview(makeGrid(entries: entries, columns: 2))
        } else {
            contentStack.addArrangedSubview(makeList(entries: entries))
        }
    }

    private func makeGrid(entries: [(String, String)], columns: Int) -> UIView {
        let rowsStack = UIStackView()
        rowsStack.axis = .vertical
        rowsStack.spacing = 6

        var currentRow: UIStackView?
        for (i, entry) in entries.enumerated() {
            if i % columns == 0 {
                let row = UIStackView()
                row.axis = .horizontal
                row.spacing = 8
                row.distribution = .fillEqually
                rowsStack.addArrangedSubview(row)
                currentRow = row
            }
            currentRow?.addArrangedSubview(makeEntryLabel(entry.0, code: entry.1))
        }

        if let row = currentRow, row.arrangedSubviews.count < columns {
            for _ in row.arrangedSubviews.count..<columns {
                row.addArrangedSubview(UIView())
            }
        }
        return rowsStack
    }

    private func makeList(entries: [(String, String)]) -> UIView {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 6
        for entry in entries {
            let label = UILabel()
            label.text = entry.0.isEmpty ? entry.1 : "\(entry.0)  \(entry.1)"
            label.font = Theme.body(15)
            label.textColor = Theme.ink
            label.numberOfLines = 0
            stack.addArrangedSubview(label)
        }
        return stack
    }

    private func makeEntryLabel(_ symbol: String, code: String) -> UILabel {
        let label = UILabel()
        label.font = Theme.morse(15)
        label.textColor = Theme.ink
        label.text = "\(symbol)   \(code)"
        return label
    }
}
