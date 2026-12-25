//
//  PanelUsuarioViewController.swift
//  AppP01
//
//  Panel 3: inicio del cliente (próxima cita, accesos rápidos, mascotas y recordatorios).
//

import UIKit

final class PanelUsuarioViewController: BaseViewController {

    override var currentScreen: Screen { return .panelUsuario }
    override var tabDestinations: [Screen] { return [.panelUsuario, .misCitas, .misMascotas, .miPerfil] }

    override func viewDidLoad() {
        super.viewDidLoad()

        for id in ["lblNextTime", "lblNextService", "lblNextVet", "lblGreeting"] {
            label(id)?.adjustsFontSizeToFitWidth = true
            label(id)?.minimumScaleFactor = 0.6
        }

        onPress("btnDetail") { [weak self] in self?.heroAction() }
        onTap("qaRequest") { [weak self] in
            guard let self = self else { return }
            Router.openRequest(from: self)
        }
        onTap("qaPets") { [weak self] in
            guard let self = self else { return }
            Router.go(.misMascotas, from: self)
        }
        onTap("lnkAllPets") { [weak self] in
            guard let self = self else { return }
            Router.go(.misMascotas, from: self)
        }
        onTap("petCard1") { [weak self] in
            guard let self = self else { return }
            Router.go(.misMascotas, from: self)
        }
        onTap("petCard2") { [weak self] in
            guard let self = self else { return }
            Router.go(.misMascotas, from: self)
        }
        onTap("qaVaccines") { [weak self] in self?.showVaccines() }
        onTap("qaClinic") { [weak self] in self?.showClinic() }
        onTap("cardClinic") { [weak self] in self?.showClinic() }
        onTap("btnRemSchedule") { [weak self] in self?.scheduleVaccine() }
    }

    override func reload() {
        guard let user = store.currentUser else { return }
        label("lblGreeting")?.text = "Hola, " + firstName(user.name)

        // Próxima cita
        if let next = store.nextAppointment(of: user.id) {
            let petName = store.pet(next.petId)?.name ?? "tu mascota"
            let serviceName = store.service(next.serviceId)?.name ?? "Cita"
            label("lblNextTime")?.text = Fmt.whenText(next.date)
            label("lblNextService")?.text = serviceName + " · " + petName
            label("lblNextVet")?.text = store.vet(next.vetId)?.name ?? "Veterinario por asignar"
            button("btnDetail")?.setTitle("Ver detalle", for: .normal)
        } else {
            label("lblNextTime")?.text = "Sin citas próximas"
            label("lblNextService")?.text = "Agenda la primera cita"
            label("lblNextVet")?.text = "Clínica HappyPet"
            button("btnDetail")?.setTitle("Agendar", for: .normal)
        }

        // Mascotas
        let pets = store.petsOf(user.id)
        for slot in 1...2 {
            let has = slot - 1 < pets.count
            find("petCard\(slot)")?.isHidden = !has
            if has {
                let p = pets[slot - 1]
                label("petName\(slot)")?.text = p.name
                label("petInfo\(slot)")?.text = p.species + " · " + p.age
                image("petImg\(slot)")?.image = p.image
                applyPill(container: find("petPill\(slot)"), label: label("petStatus\(slot)"), text: p.health.title, style: p.health.style)
            }
        }

        // Recordatorio
        if let pending = pets.first(where: { $0.health == .vaccinePending }) {
            label("lblRemTitle")?.text = "Vacuna pendiente"
            label("lblRemSub")?.text = pending.name + " · Vacunación por aplicar"
            find("btnRemSchedule")?.isHidden = false
        } else {
            label("lblRemTitle")?.text = "Todo al día"
            label("lblRemSub")?.text = "Tus mascotas no tienen pendientes"
            find("btnRemSchedule")?.isHidden = true
        }
    }

    // MARK: - Acciones

    private func heroAction() {
        guard let user = store.currentUser else { return }
        if let next = store.nextAppointment(of: user.id) {
            let serviceName = store.service(next.serviceId)?.name ?? "Cita"
            showAlert(serviceName, appointmentDetail(next))
        } else {
            Router.openRequest(from: self)
        }
    }

    private func pendingVaccinePet() -> Pet? {
        guard let user = store.currentUser else { return nil }
        return store.petsOf(user.id).first(where: { $0.health == .vaccinePending })
    }

    private func scheduleVaccine() {
        Router.openRequest(from: self, petId: pendingVaccinePet()?.id, serviceKeyword: "vacun")
    }

    private func showVaccines() {
        guard let user = store.currentUser else { return }
        let pets = store.petsOf(user.id)
        if pets.isEmpty {
            showAlert("Vacunas", "Aún no tienes mascotas registradas. Agrega una desde la pestaña Mascotas.")
            return
        }
        var lines: [String] = []
        for p in pets {
            let state = p.health == .vaccinePending ? "vacuna pendiente" : "al día"
            lines.append("• \(p.name): \(state)")
        }
        var actions: [SheetAction] = []
        if let pending = pendingVaccinePet() {
            actions.append(SheetAction("Agendar vacuna de \(pending.name)") { [weak self] in self?.scheduleVaccine() })
        }
        showSheet(title: "Estado de vacunas", message: lines.joined(separator: "\n"), actions: actions)
    }

    private func showClinic() {
        showAlert("Clínica HappyPet", clinicInfoText())
    }
}
