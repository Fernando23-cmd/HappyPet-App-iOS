//
//  Theme.swift
//  AppP01
//
//  Colores, textos y formatos compartidos por toda la app HappyPet.
//

import UIKit

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }
}

enum Theme {
    static let cream = UIColor(hex: 0xFFF6EC)
    static let primary = UIColor(hex: 0x996140)
    static let brown = UIColor(hex: 0x8B5A3C)
    static let peach = UIColor(hex: 0xF5A361)
    static let peachLight = UIColor(hex: 0xFDE8D0)
    static let dark = UIColor(hex: 0x2B1C14)
    static let muted = UIColor(hex: 0x998578)
    static let mid = UIColor(hex: 0x736154)
    static let line = UIColor(hex: 0xF0E3D6)
    static let grayBg = UIColor(hex: 0xF0E8DE)
    static let inactive = UIColor(hex: 0xA18C80)

    static let pendingBg = UIColor(hex: 0xFFF0CC)
    static let pendingFg = UIColor(hex: 0xB8781A)
    static let okBg = UIColor(hex: 0xDBF5E8)
    static let okFg = UIColor(hex: 0x2EA678)
    static let badBg = UIColor(hex: 0xFFE3EB)
    static let badFg = UIColor(hex: 0xDE4059)
}

struct StatusStyle {
    let bg: UIColor
    let fg: UIColor
}

extension AppointmentStatus {
    var style: StatusStyle {
        switch self {
        case .pending: return StatusStyle(bg: Theme.pendingBg, fg: Theme.pendingFg)
        case .confirmed: return StatusStyle(bg: Theme.okBg, fg: Theme.okFg)
        case .attended: return StatusStyle(bg: Theme.grayBg, fg: Theme.mid)
        case .rejected: return StatusStyle(bg: Theme.badBg, fg: Theme.badFg)
        case .cancelled: return StatusStyle(bg: Theme.badBg, fg: Theme.badFg)
        }
    }
}

extension PetHealth {
    var style: StatusStyle {
        switch self {
        case .healthy: return StatusStyle(bg: Theme.okBg, fg: Theme.okFg)
        case .vaccinePending: return StatusStyle(bg: Theme.pendingBg, fg: Theme.pendingFg)
        case .inTreatment: return StatusStyle(bg: Theme.badBg, fg: Theme.badFg)
        }
    }
}

/// Formatos de fecha y hora en español.
enum Fmt {
    private static func make(_ format: String, _ localeId: String) -> DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: localeId)
        f.dateFormat = format
        return f
    }

    static func capitalized(_ s: String) -> String {
        guard let first = s.first else { return s }
        return String(first).uppercased() + s.dropFirst()
    }

    /// 10:30 AM
    static func time(_ d: Date) -> String {
        return make("hh:mm a", "en_US_POSIX").string(from: d)
    }

    /// 10:30 (formato 24 horas)
    static func time24(_ d: Date) -> String {
        return make("HH:mm", "en_US_POSIX").string(from: d)
    }

    /// Jue 26 nov
    static func dayShort(_ d: Date) -> String {
        return capitalized(make("EEE d MMM", "es_ES").string(from: d)).replacingOccurrences(of: ".", with: "")
    }

    /// Mié
    static func weekday(_ d: Date) -> String {
        return capitalized(make("EEE", "es_ES").string(from: d)).replacingOccurrences(of: ".", with: "")
    }

    /// NOV
    static func monthShort(_ d: Date) -> String {
        return make("MMM", "es_ES").string(from: d).replacingOccurrences(of: ".", with: "").uppercased()
    }

    /// 26
    static func dayNumber(_ d: Date) -> String {
        return make("d", "es_ES").string(from: d)
    }

    /// Noviembre 2026
    static func monthYear(_ d: Date) -> String {
        return capitalized(make("LLLL yyyy", "es_ES").string(from: d))
    }

    /// Hoy · 10:30 AM / Mañana · 10:30 AM / Jue 26 nov · 10:30 AM
    static func whenText(_ d: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(d) { return "Hoy · " + time(d) }
        if cal.isDateInTomorrow(d) { return "Mañana · " + time(d) }
        return dayShort(d) + " · " + time(d)
    }

    /// Jue 26 nov, 10:30 AM
    static func fullText(_ d: Date) -> String {
        return dayShort(d) + ", " + time(d)
    }
}
