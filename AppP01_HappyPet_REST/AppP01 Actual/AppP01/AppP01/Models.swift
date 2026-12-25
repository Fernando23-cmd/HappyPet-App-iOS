//
//  Models.swift
//  AppP01
//
//  Modelos de datos de HappyPet (se guardan localmente en el dispositivo).
//

//
//  Models.swift
//  AppP01
//
//  Modelos de datos de HappyPet (se guardan localmente en el dispositivo).
//

import Foundation

enum Role: String, Codable {
    case client
    case admin
}

enum AppointmentStatus: String, Codable {
    case pending
    case confirmed
    case attended
    case rejected
    case cancelled

    var title: String {
        switch self {
        case .pending: return "Pendiente"
        case .confirmed: return "Confirmada"
        case .attended: return "Atendida"
        case .rejected: return "Rechazada"
        case .cancelled: return "Cancelada"
        }
    }

    var isActive: Bool {
        return self == .pending || self == .confirmed
    }
}

enum PetHealth: String, Codable {
    case healthy
    case vaccinePending
    case inTreatment

    var title: String {
        switch self {
        case .healthy: return "Saludable"
        case .vaccinePending: return "Vacuna pendiente"
        case .inTreatment: return "En tratamiento"
        }
    }
}

struct Account: Codable {
    var id: String
    var name: String
    var email: String
    var phone: String
    var password: String
    var role: Role
    var address: String
    var remindersOn: Bool
    var photoBase64: String = ""   // foto de perfil (JPEG en base64)
}

struct Pet: Codable {
    var id: String
    var ownerId: String
    var name: String
    var species: String
    var breed: String
    var age: String
    var sex: String
    var weight: String
    var health: PetHealth
    var photoBase64: String = ""   // foto de la mascota (JPEG en base64)

    var isCat: Bool {
        return species.lowercased().contains("gat")
    }

    var imageName: String {
        return isCat ? "avatar_mishi" : "avatar_max"
    }

    var info: String {
        return species + " · " + breed
    }
}

struct Service: Codable {
    var id: String
    var name: String
    var minutes: Int
    var price: Double
    var active: Bool
    var icon: String

    var priceText: String {
        return String(format: "S/ %.2f", price)
    }

    var durationText: String {
        return "Duración: \(minutes) min"
    }
}

struct Vet: Codable {
    var id: String
    var name: String
    var specialty: String
    var shift: Int          // 0 = mañana, 1 = tarde, 2 = día completo
    var days: [Bool]        // L M X J V S D
    var active: Bool

    var initials: String {
        let words = name.split(separator: " ").filter { !$0.hasSuffix(".") }
        var result = ""
        for w in words.prefix(2) {
            result += String(w.prefix(1)).uppercased()
        }
        return result.isEmpty ? "VT" : result
    }

    static func shiftTitle(_ shift: Int) -> String {
        switch shift {
        case 0: return "Mañana · 08:00 – 14:00"
        case 1: return "Tarde · 14:00 – 20:00"
        default: return "Día completo · 08:00 – 20:00"
        }
    }

    var shiftText: String {
        return Vet.shiftTitle(shift)
    }
}

struct Appointment: Codable {
    var id: String
    var ownerId: String
    var petId: String
    var serviceId: String
    var vetId: String
    var date: Date
    var status: AppointmentStatus
}
