//
//  MisMascotasViewController.swift
//  AppP01
//
//  Panel 6: mascotas del cliente (agregar, editar y eliminar).
//

import UIKit

final class MisMascotasViewController: BaseViewController {

    override var currentScreen: Screen { return .misMascotas }
    override var tabDestinations: [Screen] { return [.panelUsuario, .misCitas, .misMascotas, .miPerfil] }

    private var host: ListHost?

    override func viewDidLoad() {
        super.viewDidLoad()
        if let top = find("listTop"), let bar = find("tabBar") {
            host = ListHost(parent: view, top: top.bottomAnchor, topGap: 14, bottom: bar.topAnchor, bottomGap: 0)
        }
        onPress("btnAdd") { [weak self] in self?.openForm(editing: nil) }
    }

    override func reload() {
        guard let user = store.currentUser else { return }
        var cards: [UIView] = []
        let start = Calendar.current.startOfDay(for: Date())
        for p in store.petsOf(user.id) {
            var next: String? = nil
            let upcoming = store.appointmentsFor(pet: p.id).filter { $0.status.isActive && $0.date >= start }
            if let a = upcoming.sorted(by: { $0.date < $1.date }).first {
                next = "Próxima: " + Fmt.fullText(a.date)
            }
            cards.append(Cards.petCard(p, nextText: next, onTap: { [weak self] in self?.showOptions(p) }))
        }
        cards.append(Cards.addCard("Registrar nueva mascota", onTap: { [weak self] in self?.openForm(editing: nil) }))
        host?.setCards(cards)
    }

    // MARK: - Opciones de una mascota

    private func showOptions(_ p: Pet) {
        var actions: [SheetAction] = []
        actions.append(SheetAction("Solicitar cita") { [weak self] in
            guard let self = self else { return }
            Router.openRequest(from: self, petId: p.id)
        })
        actions.append(SheetAction("Editar datos") { [weak self] in self?.openForm(editing: p) })
        actions.append(SheetAction("Eliminar mascota", style: .destructive) { [weak self] in
            guard let self = self else { return }
            self.showConfirm("Eliminar a \(p.name)", "También se borrarán sus citas. Esta acción no se puede deshacer.",
                             confirmTitle: "Eliminar", destructive: true) {
                self.store.deletePet(p.id)
                self.reload()
            }
        })
        let details = "\(p.info)\n\(p.age) · \(p.sex) · \(p.weight)\nEstado: \(p.health.title)"
        showSheet(title: p.name, message: details, actions: actions)
    }

    // MARK: - Formulario

    private func normalize(_ text: String, unit: String, singular: String? = nil) -> String {
        let t = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        if let n = Double(t), abs(n) < 100000 {
            let number = n == n.rounded() ? String(Int(n)) : String(n)
            let u = n == 1 ? (singular ?? unit) : unit
            return number + " " + u
        }
        return text
    }

    private func openForm(editing pet: Pet?) {
        guard let user = store.currentUser else { return }
        let fields: [FormField] = [
            FormField(key: "photo", title: "Foto de tu mascota", value: pet?.photoBase64 ?? "", kind: .photo),
            FormField(key: "name", title: "Nombre", placeholder: "Ej. Max", value: pet?.name ?? ""),
            FormField(key: "species", title: "Especie", value: pet?.species ?? "Perro", kind: .choice(["Perro", "Gato"])),
            FormField(key: "breed", title: "Raza", placeholder: "Ej. Golden Retriever", value: pet?.breed ?? "", kind: .breed),
            FormField(key: "age", title: "Edad", placeholder: "Ej. 3 años", value: pet?.age ?? ""),
            FormField(key: "sex", title: "Sexo", value: pet?.sex ?? "Macho", kind: .choice(["Macho", "Hembra"])),
            FormField(key: "weight", title: "Peso", placeholder: "Ej. 12 kg", value: pet?.weight ?? "")
        ]
        let form = FormViewController(title: pet == nil ? "Nueva mascota" : "Editar mascota", fields: fields) { [weak self] values in
            guard let self = self else { return nil }
            let name = values["name"] ?? ""
            let breed = values["breed"] ?? ""
            if name.isEmpty { return "Escribe el nombre de tu mascota." }
            if breed.isEmpty { return "Escribe la raza (o \"Mestizo\")." }
            let age = self.normalize(values["age"] ?? "", unit: "años", singular: "año")
            let weight = self.normalize(values["weight"] ?? "", unit: "kg")
            let photo = values["photo"] ?? ""
            if var existing = pet {
                existing.name = name
                existing.species = values["species"] ?? existing.species
                existing.breed = breed
                existing.age = age
                existing.sex = values["sex"] ?? existing.sex
                existing.weight = weight
                existing.photoBase64 = photo
                self.store.updatePet(existing)
            } else {
                let newPet = Pet(id: UUID().uuidString, ownerId: user.id, name: name, species: values["species"] ?? "Perro",
                                 breed: breed, age: age, sex: values["sex"] ?? "Macho", weight: weight, health: .healthy,
                                 photoBase64: photo)
                self.store.addPet(newPet)
            }
            self.reload()
            return nil
        }
        presentForm(form)
    }
}
