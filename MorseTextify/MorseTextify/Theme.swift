//
//  Theme.swift
//  MorseTextify
//
//  Created by  Alexander Fedoseev on 06.12.2026.
//

import UIKit

enum Theme {
    // MARK: - Цвета

    /// Состаренная бумага — фон экрана
    static let background  = UIColor(red: 0.949, green: 0.910, blue: 0.816, alpha: 1.0) // #F2E8D0
    /// Слегка более светлый тон — «лист», на котором вводят текст
    static let paperInset  = UIColor(red: 0.965, green: 0.937, blue: 0.855, alpha: 1.0) // #F6EFDA
    /// Железо-галловые чернила
    static let ink         = UIColor(red: 0.165, green: 0.122, blue: 0.078, alpha: 1.0) // #2A1F14
    /// Менее контрастный оттенок чернил (второстепенный текст)
    static let inkSubtle   = UIColor(red: 0.376, green: 0.306, blue: 0.216, alpha: 1.0) // #604E37
    /// Плейсхолдер — как карандашная пометка
    static let placeholder = UIColor(red: 0.545, green: 0.478, blue: 0.380, alpha: 1.0) // #8B7A61
    /// Обводка полей — потемневшее золотое тиснение
    static let border      = UIColor(red: 0.659, green: 0.565, blue: 0.416, alpha: 1.0) // #A8906A
    /// Акцент — тёмно-бордовый (кожа, сургуч)
    static let accent      = UIColor(red: 0.420, green: 0.227, blue: 0.180, alpha: 1.0) // #6B3A2E
    /// Янтарная подсветка текущего символа
    static let highlight   = UIColor(red: 0.831, green: 0.702, blue: 0.380, alpha: 1.0) // #D4B361

    // MARK: - Шрифты

    /// Основной текст (пишущая машинка)
    static func body(_ size: CGFloat) -> UIFont {
        UIFont(name: "AmericanTypewriter", size: size)
            ?? UIFont.systemFont(ofSize: size)
    }

    /// Жирный вариант основного шрифта
    static func bodyBold(_ size: CGFloat) -> UIFont {
        UIFont(name: "AmericanTypewriter-Bold", size: size)
            ?? UIFont.systemFont(ofSize: size, weight: .bold)
    }

    /// Моноширинный телеграфный — для точек и тире
    static func morse(_ size: CGFloat) -> UIFont {
        UIFont(name: "CourierNewPS-BoldMT", size: size)
            ?? UIFont.monospacedSystemFont(ofSize: size, weight: .bold)
    }
}
