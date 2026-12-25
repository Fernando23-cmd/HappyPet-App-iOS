//
//  ServiciosViewController.swift
//  AppP01
//
//  Panel 11: catálogo de servicios (crear, editar, activar/desactivar y eliminar).
//

import UIKit

final class ServiciosViewController: BaseViewController {

    override var currentScreen: Screen { return .servicios }
    override var tabDestinations: [Screen] { return [.panelAdmin, .gestionCitas, .pacientes, .servicios, .veterinarios] }

    private var host: ListHost?

    override func viewDidLoad() {
        super.viewDidLoad()
        store.refreshServices()      // petición REST (URLSession) a Firestore
        if let top = find("listTop"), let bar = find("tabBar") {
            host = ListHost(parent: view, top: top.bottomAnchor, topGap: 12, bottom: bar.topAnchor, bottomGap: 0)
        }
        onPress("btnNew") { [weak self] in self?.openForm(editing: nil) }
    }

    override func reload() {
        var cards: [UIView] = []
        for s in store.services {
            cards.append(Cards.serviceCard(s,
                                           onTap: { [weak self] in self?.showOptions(s) },
                                           onToggle: { [weak self] in self?.toggleActive(s) }))
        }
        cards.append(Cards.addCard("Agregar nuevo servicio", onTap: { [weak self] in self?.openForm(editing: nil) }))
        host?.setCards(cards, keepOffset: true)
    }

    private func toggleActive(_ s: Service) {
        var updated = s
        updated.active.toggle()
        store.updateService(updated)
        reload()
    }

    private func showOptions(_ s: Service) {
        var actions: [SheetAction] = []
        actions.append(SheetAction("Editar servicio") { [weak self] in self?.openForm(editing: s) })
        actions.append(SheetAction(s.active ? "Desactivar" : "Activar") { [weak self] in self?.toggleActive(s) })
        actions.append(SheetAction("Eliminar servicio", style: .destructive) { [weak self] in
            guard let self = self else { return }
            self.showConfirm("Eliminar servicio", "¿Quieres eliminar \"\(s.name)\" del catálogo?", confirmTitle: "Eliminar", destructive: true) {
                self.store.deleteService(s.id)
                self.reload()
            }
        })
        showSheet(title: s.name, message: s.priceText + " · " + s.durationText, actions: actions)
    }

    private func iconFor(_ name: String) -> String {
        let n = name.lowercased()
        if n.contains("baño") || n.contains("groom") || n.contains("estétic") { return "drop" }
        if n.contains("vacun") { return "syringe" }
        if n.contains("consulta") { return "heart" }
        if n.contains("desparas") { return "checkmark.shield" }
        return "pawprint.fill"
    }

    private func openForm(editing service: Service?) {
        let fields: [FormField] = [
            FormField(key: "name", title: "Nombre del servicio", placeholder: "Ej. Corte de uñas", value: service?.name ?? ""),
            FormField(key: "minutes", title: "Duración (minutos)", placeholder: "Ej. 30", value: service == nil ? "" : String(service?.minutes ?? 30), kind: .number),
            FormField(key: "price", title: "Precio (S/)", placeholder: "Ej. 50", value: service == nil ? "" : String(format: "%.2f", service?.price ?? 0), kind: .number)
        ]
        let form = FormViewController(title: service == nil ? "Nuevo servicio" : "Editar servicio", fields: fields) { [weak self] values in
            guard let self = self else { return nil }
            let name = values["name"] ?? ""
            if name.isEmpty { return "Escribe el nombre del servicio." }
            guard let minutes = Int(values["minutes"] ?? ""), minutes > 0 else { return "La duración debe ser un número de minutos mayor a 0." }
            let priceText = (values["price"] ?? "").replacingOccurrences(of: ",", with: ".")
            guard let price = Double(priceText), price >= 0 else { return "El precio debe ser un número, por ejemplo 50 o 49.90." }
            if var existing = service {
                existing.name = name
                existing.minutes = minutes
                existing.price = price
                self.store.updateService(existing)
            } else {
                let created = Service(id: UUID().uuidString, name: name, minutes: minutes, price: price, active: true, icon: self.iconFor(name))
                self.store.addService(created)
            }
            self.reload()
            return nil
        }
        presentForm(form)
    }
}
