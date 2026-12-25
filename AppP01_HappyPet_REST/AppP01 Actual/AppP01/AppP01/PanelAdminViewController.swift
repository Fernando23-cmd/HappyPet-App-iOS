//
//  PanelAdminViewController.swift
//  AppP01
//
//  Panel 8: inicio del administrador (resumen del día y citas por atender).
//

import UIKit

final class PanelAdminViewController: BaseViewController {

    override var currentScreen: Screen { return .panelAdmin }
    override var tabDestinations: [Screen] { return [.panelAdmin, .gestionCitas, .pacientes, .servicios, .veterinarios] }

    private var appointmentA: Appointment?
    private var appointmentB: Appointment?
    private let emptyLabel = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()

        onTap("pillOpen") { [weak self] in
            guard let self = self else { return }
            self.store.clinicOpen.toggle()
            self.store.save()
            self.paintOpenState()
        }
        for i in 1...4 {
            onTap("kpiCard\(i)") { [weak self] in
                guard let self = self else { return }
                Router.go(.gestionCitas, from: self)
            }
        }
        onTap("lnkAll") { [weak self] in
            guard let self = self else { return }
            Router.go(.gestionCitas, from: self)
        }

        onPress("aBtn1") { [weak self] in
            guard let self = self, let a = self.appointmentA else { return }
            self.store.setStatus(a.id, .confirmed)
            self.reload()
        }
        onPress("aBtn2") { [weak self] in
            guard let self = self, let a = self.appointmentA else { return }
            self.showConfirm("Rechazar cita", "¿Quieres rechazar esta solicitud?", confirmTitle: "Rechazar", destructive: true) {
                self.store.setStatus(a.id, .rejected)
                self.reload()
            }
        }
        onPress("bBtn1") { [weak self] in
            guard let self = self, let a = self.appointmentB else { return }
            self.store.setStatus(a.id, .attended)
            self.reload()
        }

        label("lblSection")?.text = "Citas por atender"

        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        emptyLabel.text = "No hay citas por atender"
        emptyLabel.font = UIFont.systemFont(ofSize: 14)
        emptyLabel.textColor = Theme.muted
        emptyLabel.textAlignment = .center
        emptyLabel.isHidden = true
        view.addSubview(emptyLabel)
        if let anchor = find("lnkAll") {
            NSLayoutConstraint.activate([
                emptyLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
                emptyLabel.topAnchor.constraint(equalTo: anchor.bottomAnchor, constant: 70)
            ])
        }
    }

    override func reload() {
        guard let user = store.currentUser else { return }
        label("lblGreeting")?.text = "¡Hola, " + displayName(user.name) + "!"
        paintOpenState()

        let today = store.appointmentsToday()
        let activeToday = today.filter { $0.status != .cancelled && $0.status != .rejected }.count
        let attendedToday = today.filter { $0.status == .attended }.count
        let pending = store.count(.pending)
        let confirmed = store.count(.confirmed)

        label("kpiToday")?.text = "\(activeToday)"
        label("kpiSub1")?.text = "Programadas hoy"
        label("kpiPending")?.text = "\(pending)"
        label("kpiSub2")?.text = pending > 0 ? "Requieren acción" : "Todo al día"
        label("kpiConfirmed")?.text = "\(confirmed)"
        label("kpiSub3")?.text = "Por atender"
        label("kpiAttended")?.text = "\(attendedToday)"
        label("kpiSub4")?.text = "Completadas hoy"

        let pendingList = store.appointments.filter { $0.status == .pending }.sorted { $0.date < $1.date }
        let confirmedList = store.appointments.filter { $0.status == .confirmed }.sorted { $0.date < $1.date }
        appointmentA = pendingList.first
        appointmentB = confirmedList.first
        bind("a", appointmentA, cardId: "cardA")
        bind("b", appointmentB, cardId: "cardB")
        emptyLabel.isHidden = appointmentA != nil || appointmentB != nil
    }

    private func displayName(_ full: String) -> String {
        let parts = full.split(separator: " ")
        if parts.count >= 2 && parts[0].hasSuffix(".") { return String(parts[0]) + " " + String(parts[1]) }
        return parts.first.map { String($0) } ?? full
    }

    private func paintOpenState() {
        let open = store.clinicOpen
        label("lblOpen")?.text = open ? "Abierto" : "Cerrado"
        label("lblOpen")?.textColor = open ? Theme.okFg : Theme.badFg
        find("pillOpen")?.backgroundColor = open ? Theme.okBg : Theme.badBg
        find("dotOpen")?.backgroundColor = open ? Theme.okFg : Theme.badFg
    }

    private func pillText(_ a: Appointment) -> String {
        let cal = Calendar.current
        var when = Fmt.time(a.date)
        if cal.isDateInTomorrow(a.date) {
            when = "Mañana " + Fmt.time24(a.date)
        } else if !cal.isDateInToday(a.date) {
            when = Fmt.dayNumber(a.date) + " " + Fmt.monthShort(a.date).lowercased() + " " + Fmt.time24(a.date)
        }
        return when + " · " + a.status.title
    }

    private func bind(_ prefix: String, _ a: Appointment?, cardId: String) {
        find(cardId)?.isHidden = a == nil
        guard let ap = a else { return }
        let pet = store.pet(ap.petId)
        label(prefix + "Time")?.text = pillText(ap)
        label(prefix + "Service")?.text = store.service(ap.serviceId)?.name ?? "Servicio"
        label(prefix + "Pet")?.text = pet?.name ?? "Mascota"
        label(prefix + "Breed")?.text = "(" + (pet?.breed ?? "") + ")"
        label(prefix + "Owner")?.text = store.account(ap.ownerId)?.name ?? "Cliente"
    }
}
