//
//  MisCitasViewController.swift
//  AppP01
//
//  Panel 5: citas del cliente con filtros por estado.
//

import UIKit

final class MisCitasViewController: BaseViewController {

    override var currentScreen: Screen { return .misCitas }
    override var tabDestinations: [Screen] { return [.panelUsuario, .misCitas, .misMascotas, .miPerfil] }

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
        onTap("btnFab") { [weak self] in
            guard let self = self else { return }
            Router.openRequest(from: self)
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
        guard let user = store.currentUser else { return }
        styleSegments()

        var list = store.appointmentsOf(user.id)
        var emptyText = "Aún no tienes citas.\nToca + para solicitar la primera."
        switch filterIndex {
        case 1:
            list = list.filter { $0.status == .pending }
            emptyText = "No tienes citas pendientes."
        case 2:
            list = list.filter { $0.status == .confirmed }
            emptyText = "No tienes citas confirmadas."
        case 3:
            list = list.filter { $0.status == .attended }
            emptyText = "Aún no tienes citas atendidas."
        default:
            break
        }

        var cards: [UIView] = []
        for a in list {
            cards.append(Cards.clientAppointment(a, onTap: { [weak self] in self?.showDetail(a) }))
        }
        if cards.isEmpty { cards.append(UI.emptyState(emptyText)) }
        host?.setCards(cards)
    }

    private func showDetail(_ a: Appointment) {
        let serviceName = store.service(a.serviceId)?.name ?? "Cita"
        var actions: [SheetAction] = []
        if a.status.isActive {
            actions.append(SheetAction("Cancelar cita", style: .destructive) { [weak self] in
                guard let self = self else { return }
                self.showConfirm("Cancelar cita", "¿Quieres cancelar esta cita?", confirmTitle: "Sí, cancelar", destructive: true) {
                    self.store.setStatus(a.id, .cancelled)
                    self.reload()
                }
            })
        }
        showSheet(title: serviceName, message: appointmentDetail(a), actions: actions)
    }
}
