//
//  VeterinariosViewController.swift
//  AppP01
//
//  Panel 10: veterinarios, turnos y días de atención.
//

import UIKit

final class VeterinariosViewController: BaseViewController {

    override var currentScreen: Screen { return .veterinarios }
    override var tabDestinations: [Screen] { return [.panelAdmin, .gestionCitas, .pacientes, .servicios, .veterinarios] }

    private var host: ListHost?
    private var draft: [Vet] = []
    private var dirty = false

    override func viewDidLoad() {
        super.viewDidLoad()
        if let top = find("listTop"), let save = find("btnSave") {
            host = ListHost(parent: view, top: top.bottomAnchor, topGap: 12, bottom: save.topAnchor, bottomGap: 10)
        }
        onPress("btnNew") { [weak self] in self?.openNewVetForm() }
        onPress("btnSave") { [weak self] in self?.saveAvailability() }
    }

    override func reload() {
        if !dirty { draft = store.vets }
        var cards: [UIView] = []
        let cal = Calendar.current
        for (i, v) in draft.enumerated() {
            let index = i
            let count = store.appointments.filter { $0.vetId == v.id && $0.status.isActive && cal.isDateInToday($0.date) }.count
            let card = Cards.vetCard(v, index: i, appointmentsToday: count,
                                     onToggle: { [weak self] on in
                                         self?.draft[index].active = on
                                         self?.dirty = true
                                     },
                                     onShift: { [weak self] in self?.pickShift(index) },
                                     onDay: { [weak self] day in self?.toggleDay(index, day) })
            cards.append(card)
        }
        if cards.isEmpty { cards.append(UI.emptyState("Aún no hay veterinarios registrados.")) }
        host?.setCards(cards, keepOffset: true)
    }

    private func toggleDay(_ index: Int, _ day: Int) {
        guard index < draft.count, day < draft[index].days.count else { return }
        draft[index].days[day].toggle()
        dirty = true
        reload()
    }

    private func pickShift(_ index: Int) {
        guard index < draft.count else { return }
        var actions: [SheetAction] = []
        for s in 0..<3 {
            let shift = s
            actions.append(SheetAction(Vet.shiftTitle(s)) { [weak self] in
                self?.draft[index].shift = shift
                self?.dirty = true
                self?.reload()
            })
        }
        showSheet(title: "Turno de " + draft[index].name, message: nil, actions: actions)
    }

    private func saveAvailability() {
        store.setVets(draft)
        dirty = false
        showAlert("Disponibilidad guardada", "Los cambios ya se aplican a las nuevas citas.")
    }

    private func openNewVetForm() {
        let shifts = ["Mañana", "Tarde", "Día completo"]
        let fields: [FormField] = [
            FormField(key: "name", title: "Nombre", placeholder: "Ej. Dr. Luis Paredes"),
            FormField(key: "specialty", title: "Especialidad", placeholder: "Ej. Medicina general"),
            FormField(key: "shift", title: "Turno", value: "Mañana", kind: .choice(shifts))
        ]
        let form = FormViewController(title: "Nuevo veterinario", fields: fields) { [weak self] values in
            guard let self = self else { return nil }
            let name = values["name"] ?? ""
            let specialty = values["specialty"] ?? ""
            if name.isEmpty { return "Escribe el nombre del veterinario." }
            if specialty.isEmpty { return "Escribe la especialidad." }
            let shift = shifts.firstIndex(of: values["shift"] ?? "") ?? 0
            let vet = Vet(id: UUID().uuidString, name: name, specialty: specialty, shift: shift,
                          days: [true, true, true, true, true, true, false], active: true)
            self.draft.append(vet)
            self.store.setVets(self.draft)
            self.dirty = false
            self.reload()
            return nil
        }
        presentForm(form)
    }
}
