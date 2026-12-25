//
//  AppointmentText.swift
//  AppP01
//
//  Textos de detalle compartidos por los paneles de cliente y administrador.
//

import UIKit

extension BaseViewController {

    func appointmentDetail(_ a: Appointment) -> String {
        let svc = store.service(a.serviceId)
        let pet = store.pet(a.petId)
        var lines: [String] = []
        lines.append("Mascota: " + (pet?.name ?? "—"))
        lines.append("Servicio: " + (svc?.name ?? "—"))
        lines.append("Fecha: " + Fmt.fullText(a.date))
        lines.append("Veterinario: " + (store.vet(a.vetId)?.name ?? "Por asignar"))
        if let s = svc { lines.append("Precio: " + s.priceText) }
        lines.append("Estado: " + a.status.title)
        return lines.joined(separator: "\n")
    }

    func clinicInfoText() -> String {
        let state = store.clinicOpen ? "Abierto ahora" : "Cerrado por el momento"
        return "Horario: lunes a sábado, 8:00 AM – 8:00 PM\nDirección: Av. Los Olivos 123, Lima\nTeléfono: (01) 555-0123\nCorreo: soporte@happypet.pe\n\nEstado: " + state
    }
}
