//
//  PacientesViewController.swift
//  AppP01
//
//  Panel 12: directorio de pacientes con buscador, historial y estado de salud.
//

import UIKit

final class PacientesViewController: BaseViewController {

    override var currentScreen: Screen { return .pacientes }
    override var tabDestinations: [Screen] { return [.panelAdmin, .gestionCitas, .pacientes, .servicios, .veterinarios] }

    private var host: ListHost?

    override func viewDidLoad() {
        super.viewDidLoad()
        if let search = find("searchBar"), let bar = find("tabBar") {
            host = ListHost(parent: view, top: search.bottomAnchor, topGap: 12, bottom: bar.topAnchor, bottomGap: 0)
        }
        field("txtSearch")?.delegate = self
        field("txtSearch")?.returnKeyType = .search
        field("txtSearch")?.autocorrectionType = .no
        field("txtSearch")?.addAction(UIAction { [weak self] _ in self?.reload() }, for: .editingChanged)
    }

    override func reload() {
        let query = (field("txtSearch")?.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var cards: [UIView] = []
        let sorted = store.pets.sorted { $0.name.lowercased() < $1.name.lowercased() }
        for p in sorted {
            let owner = store.account(p.ownerId)?.name ?? "Sin dueño"
            if !query.isEmpty && !p.name.lowercased().contains(query) && !owner.lowercased().contains(query) { continue }
            cards.append(Cards.patientCard(p, ownerName: owner, onTap: { [weak self] in self?.showHistory(p) }))
        }
        if cards.isEmpty { cards.append(UI.emptyState("No se encontraron pacientes.")) }
        host?.setCards(cards)
    }

    private func showHistory(_ p: Pet) {
        let owner = store.account(p.ownerId)?.name ?? "Sin dueño"
        var lines: [String] = []
        for a in store.appointmentsFor(pet: p.id).prefix(6) {
            let service = store.service(a.serviceId)?.name ?? "Servicio"
            lines.append("• \(Fmt.dayShort(a.date)) \(Fmt.time(a.date)) · \(service) (\(a.status.title))")
        }
        let history = lines.isEmpty ? "Sin citas registradas." : lines.joined(separator: "\n")
        let message = "Dueño: \(owner)\n\(p.info) · \(p.age) · \(p.weight)\nEstado: \(p.health.title)\n\nHistorial:\n\(history)"

        var actions: [SheetAction] = []
        let options: [PetHealth] = [.healthy, .vaccinePending, .inTreatment]
        for h in options where h != p.health {
            actions.append(SheetAction("Marcar como: " + h.title) { [weak self] in
                guard let self = self else { return }
                var updated = p
                updated.health = h
                self.store.updatePet(updated)
                self.reload()
            })
        }
        showSheet(title: p.name, message: message, actions: actions)
    }
}
