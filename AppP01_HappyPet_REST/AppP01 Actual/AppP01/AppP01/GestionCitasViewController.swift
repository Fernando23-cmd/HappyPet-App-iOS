//
//  GestionCitasViewController.swift
//  AppP01
//
//  Panel 9: gestión de citas del administrador (confirmar, rechazar, atender, cancelar).
//

import UIKit

final class GestionCitasViewController: BaseViewController {

    override var currentScreen: Screen { return .gestionCitas }
    override var tabDestinations: [Screen] { return [.panelAdmin, .gestionCitas, .pacientes, .servicios, .veterinarios] }

    private var host: ListHost?
    private var filterIndex = 0

    override func viewDidLoad() {
        super.viewDidLoad()
        if let segment = find("segmentBar"), let bar = find("tabBar") {
            host = ListHost(parent: view, top: segment.bottomAnchor, topGap: 14, bottom: bar.topAnchor, bottomGap: 0)
        }
        for i in 1...4 {
            let index = i - 1
            onPress("seg\(i)") { [weak self] in
                self?.filterIndex = index
                self?.reload()
            }
        }
    }

    private func styleSegments() {
        for i in 1...4 {
            guard let b = button("seg\(i)") else { continue }
            let selected = i - 1 == filterIndex
            b.backgroundColor = selected ? Theme.primary : UIColor.clear
            b.setTitleColor(selected ? UIColor.white : Theme.mid, for: .normal)
            b.titleLabel?.font = selected ? UIFont.boldSystemFont(ofSize: 13) : UIFont.systemFont(ofSize: 13)
        }
    }

    override func reload() {
        styleSegments()
        var list = store.ordered(store.appointments)
        var emptyText = "No hay citas registradas."
        switch filterIndex {
        case 1:
            list = list.filter { $0.status == .pending }
            emptyText = "No hay citas pendientes."
        case 2:
            list = list.filter { $0.status == .confirmed }
            emptyText = "No hay citas confirmadas."
        case 3:
            list = list.filter { $0.status == .attended }
            emptyText = "Aún no hay citas atendidas."
        default:
            break
        }

        var cards: [UIView] = []
        for a in list {
            cards.append(Cards.adminAppointment(a, buttons: buttons(for: a), onTap: nil))
        }
        if cards.isEmpty { cards.append(UI.emptyState(emptyText)) }
        host?.setCards(cards, keepOffset: true)
    }

    private func buttons(for a: Appointment) -> [CardButton] {
        switch a.status {
        case .pending:
            return [
                CardButton("Confirmar", .green) { [weak self] in self?.change(a, to: .confirmed) },
                CardButton("Rechazar", .red) { [weak self] in
                    self?.ask("Rechazar cita", "¿Quieres rechazar esta solicitud?", "Rechazar") { self?.change(a, to: .rejected) }
                }
            ]
        case .confirmed:
            return [
                CardButton("Marcar atendida", .primary) { [weak self] in self?.change(a, to: .attended) },
                CardButton("Cancelar", .ghostRed) { [weak self] in
                    self?.ask("Cancelar cita", "¿Quieres cancelar esta cita?", "Sí, cancelar") { self?.change(a, to: .cancelled) }
                }
            ]
        default:
            return []
        }
    }

    private func change(_ a: Appointment, to status: AppointmentStatus) {
        store.setStatus(a.id, status)
        reload()
    }

    private func ask(_ title: String, _ message: String, _ confirmTitle: String, _ action: @escaping () -> Void) {
        showConfirm(title, message, confirmTitle: confirmTitle, destructive: true, onConfirm: action)
    }
}
