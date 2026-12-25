//
//  SolicitarCitaViewController.swift
//  AppP01
//
//  Panel 4: solicitar una cita en 4 pasos (mascota, servicio, fecha y hora).
//

import UIKit

final class SolicitarCitaViewController: BaseViewController {

    override var currentScreen: Screen { return .solicitarCita }

    private var pets: [Pet] = []
    private var services: [Service] = []
    private var days: [Date] = []
    private let slotTimes: [(Int, Int)] = [(9, 0), (10, 30), (11, 30), (14, 0), (15, 30), (16, 30), (17, 0), (18, 0)]

    private var petIndex = 0
    private var serviceIndex = 0
    private var dayIndex = 0
    private var slotIndex = -1
    private var firstLoad = true
    private var warnedNoPets = false

    override func viewDidLoad() {
        super.viewDidLoad()
        store.refreshServices()      // petición REST (URLSession) a Firestore
        find("petOptCheck1")?.isHidden = true

        onTap("btnBack") { [weak self] in self?.goBack() }
        onPress("btnConfirm") { [weak self] in self?.confirm() }
        for i in 0..<2 {
            onTap("petOpt\(i + 1)") { [weak self] in self?.tapPet(slot: i) }
        }
        for i in 0..<4 {
            onTap("svcOpt\(i + 1)") { [weak self] in self?.selectService(i) }
        }
        for i in 0..<5 {
            onTap("dateOpt\(i + 1)") { [weak self] in self?.selectDay(i) }
        }
        for i in 0..<8 {
            onTap("timeOpt\(i + 1)") { [weak self] in self?.selectSlot(i) }
        }
        // Las etiquetas de servicio ahora llevan 2 líneas (nombre + precio): se libera la altura fija.
        for i in 1...4 {
            if let l = label("svcName\(i)") {
                for c in l.constraints where c.firstAttribute == .height { c.isActive = false }
                l.numberOfLines = 2
            }
        }
        label("lblSummary")?.adjustsFontSizeToFitWidth = true
        label("lblSummary")?.minimumScaleFactor = 0.7
    }

    override func reload() {
        guard let user = store.currentUser else { return }
        pets = store.petsOf(user.id)
        services = store.services.filter { $0.active }
        let start = Calendar.current.startOfDay(for: Date())
        days = []
        for i in 0..<5 {
            days.append(Calendar.current.date(byAdding: .day, value: i, to: start) ?? start)
        }

        if firstLoad {
            firstLoad = false
            if let id = Router.requestPetId, let idx = pets.firstIndex(where: { $0.id == id }) { petIndex = idx }
            if let key = Router.requestServiceKeyword,
               let idx = services.firstIndex(where: { $0.name.lowercased().contains(key.lowercased()) }) { serviceIndex = idx }
            Router.requestPetId = nil
            Router.requestServiceKeyword = nil
        }
        if petIndex >= pets.count { petIndex = 0 }
        if serviceIndex >= services.count { serviceIndex = 0 }

        paint()

        if pets.isEmpty && !warnedNoPets {
            warnedNoPets = true
            showConfirm("Registra una mascota", "Para pedir una cita primero necesitas registrar una mascota.", confirmTitle: "Registrar") { [weak self] in
                guard let self = self else { return }
                Router.go(.misMascotas, from: self)
            }
        }
    }

    private func goBack() {
        Router.go(Router.requestOrigin, from: self)
    }

    // MARK: - Selección

    private func tapPet(slot: Int) {
        if pets.isEmpty { return }
        if pets.count <= 2 {
            if slot < pets.count { petIndex = slot }
            paint()
        } else if slot == 1 {
            var actions: [SheetAction] = []
            for (i, p) in pets.enumerated() {
                let index = i
                actions.append(SheetAction(p.name + " · " + p.species) { [weak self] in
                    self?.petIndex = index
                    self?.paint()
                })
            }
            showSheet(title: "Elegir mascota", message: nil, actions: actions)
        }
    }

    private func selectService(_ i: Int) {
        if i < services.count {
            serviceIndex = i
            paint()
        }
    }

    private func selectDay(_ i: Int) {
        if i < days.count {
            dayIndex = i
            paint()
        }
    }

    private func selectSlot(_ i: Int) {
        if slotAvailable(i) {
            slotIndex = i
            paint()
        } else {
            showAlert("Horario no disponible", "Ese horario ya está ocupado o no hay veterinario disponible. Elige otro.")
        }
    }

    // MARK: - Datos del paso 4

    private func selectedService() -> Service? {
        return serviceIndex < services.count ? services[serviceIndex] : nil
    }

    private func slotDate(_ slot: Int) -> Date {
        let day = days[dayIndex]
        let t = slotTimes[slot]
        return Calendar.current.date(bySettingHour: t.0, minute: t.1, second: 0, of: day) ?? day
    }

    private func slotAvailable(_ slot: Int) -> Bool {
        guard let svc = selectedService(), dayIndex < days.count else { return false }
        return store.isSlotAvailable(serviceId: svc.id, at: slotDate(slot))
    }

    // MARK: - Pintado

    private func paint() {
        paintPets()
        paintServices()
        paintDays()
        paintSlots()
        paintSummary()
    }

    private func paintPets() {
        let white = UIColor.white
        for slot in 0..<2 {
            let n = slot + 1
            var visible = slot < pets.count
            if pets.count > 2 { visible = true }
            find("petOpt\(n)")?.isHidden = !visible
            if !visible { continue }

            var selected = slot == petIndex
            if pets.count > 2 {
                selected = slot == 0
                if slot == 0 {
                    bindPet(pets[petIndex], slot: n)
                } else {
                    label("petOptName\(n)")?.text = "Otra mascota"
                    label("petOptInfo\(n)")?.text = "Elegir de la lista"
                    image("petOptImg\(n)")?.contentMode = .center
                    image("petOptImg\(n)")?.tintColor = Theme.peach
                    image("petOptImg\(n)")?.image = UIImage(systemName: "pawprint.fill")
                }
            } else {
                bindPet(pets[slot], slot: n)
            }
            find("petOpt\(n)")?.backgroundColor = selected ? Theme.peach : white
            find("petOptIn\(n)")?.backgroundColor = white
        }
    }

    private func bindPet(_ p: Pet, slot n: Int) {
        label("petOptName\(n)")?.text = p.name
        label("petOptInfo\(n)")?.text = p.species
        image("petOptImg\(n)")?.contentMode = .scaleAspectFill
        image("petOptImg\(n)")?.image = p.image
    }

    private func paintServices() {
        for i in 0..<4 {
            let n = i + 1
            let has = i < services.count
            find("svcOpt\(n)")?.isHidden = !has
            if !has { continue }
            let s = services[i]
            let selected = i == serviceIndex
            let text = NSMutableAttributedString(string: s.name + "\n", attributes: [
                .font: UIFont.systemFont(ofSize: 13), .foregroundColor: Theme.dark])
            text.append(NSAttributedString(string: s.priceText, attributes: [
                .font: UIFont.boldSystemFont(ofSize: 13), .foregroundColor: selected ? Theme.dark : Theme.primary]))
            label("svcName\(n)")?.attributedText = text
            label("svcName\(n)")?.adjustsFontSizeToFitWidth = true
            label("svcName\(n)")?.minimumScaleFactor = 0.7
            image("svcIcon\(n)")?.image = UIImage(systemName: s.icon)
            find("svcOpt\(n)")?.backgroundColor = i == serviceIndex ? Theme.peach : UIColor.white
            find("svcOptIn\(n)")?.backgroundColor = UIColor.white
        }
    }

    private func paintDays() {
        if dayIndex < days.count { label("lblMonth")?.text = Fmt.monthYear(days[dayIndex]) }
        for i in 0..<5 {
            let n = i + 1
            if i >= days.count { continue }
            let selected = i == dayIndex
            label("dateDow\(n)")?.text = i == 0 ? "Hoy" : Fmt.weekday(days[i])
            label("dateNum\(n)")?.text = Fmt.dayNumber(days[i])
            find("dateOpt\(n)")?.backgroundColor = selected ? Theme.primary : UIColor.white
            label("dateDow\(n)")?.textColor = selected ? UIColor.white : Theme.muted
            label("dateNum\(n)")?.textColor = selected ? UIColor.white : Theme.dark
        }
    }

    private func paintSlots() {
        if dayIndex >= days.count { return }
        if slotIndex >= 0 && !slotAvailable(slotIndex) { slotIndex = -1 }
        if slotIndex < 0 {
            for i in 0..<slotTimes.count where slotAvailable(i) {
                slotIndex = i
                break
            }
        }
        for i in 0..<slotTimes.count {
            let n = i + 1
            let t = slotTimes[i]
            let text = String(format: "%02d:%02d", t.0, t.1)
            let available = slotAvailable(i)
            let selected = i == slotIndex
            label("timeLbl\(n)")?.text = text
            if selected {
                find("timeOpt\(n)")?.backgroundColor = Theme.peach
                label("timeLbl\(n)")?.textColor = UIColor.white
                label("timeLbl\(n)")?.font = UIFont.boldSystemFont(ofSize: 14)
            } else if available {
                find("timeOpt\(n)")?.backgroundColor = UIColor.white
                label("timeLbl\(n)")?.textColor = Theme.dark
                label("timeLbl\(n)")?.font = UIFont.systemFont(ofSize: 14)
            } else {
                find("timeOpt\(n)")?.backgroundColor = Theme.grayBg
                label("timeLbl\(n)")?.textColor = Theme.inactive
                label("timeLbl\(n)")?.font = UIFont.systemFont(ofSize: 14)
            }
        }
    }

    private func paintSummary() {
        guard !pets.isEmpty, let svc = selectedService(), slotIndex >= 0, dayIndex < days.count else {
            label("lblSummary")?.text = "Elige mascota, servicio, fecha y hora"
            return
        }
        label("lblSummary")?.text = pets[petIndex].name + " · " + svc.name + " · " + svc.priceText + " · " + Fmt.fullText(slotDate(slotIndex))
    }

    // MARK: - Confirmar

    private func confirm() {
        guard let user = store.currentUser else { return }
        if pets.isEmpty {
            showAlert("Sin mascotas", "Primero registra una mascota en la pestaña Mascotas.")
            return
        }
        guard let svc = selectedService() else {
            showAlert("Elige un servicio", "Selecciona el servicio que necesitas.")
            return
        }
        if slotIndex < 0 {
            showAlert("Elige un horario", "No hay horarios libres ese día. Prueba con otra fecha.")
            return
        }
        let pet = pets[petIndex]
        let date = slotDate(slotIndex)

        // Veterinarios libres en ese horario: el cliente elige uno (el recomendado viene marcado).
        let free = store.availableVets(at: date)
        if free.isEmpty {
            showAlert("Horario no disponible", "No hay veterinarios libres en ese horario. Elige otro.")
            paint()
            return
        }
        let recommended = store.availableVet(serviceId: svc.id, at: date)
        let sheet = ConfirmarCitaViewController(pet: pet, service: svc, date: date, vets: free,
                                                recommendedId: recommended?.id) { [weak self] vet in
            self?.createAppointment(user: user, pet: pet, service: svc, date: date, vet: vet)
        }
        present(sheet, animated: true, completion: nil)
    }

    private func createAppointment(user: Account, pet: Pet, service svc: Service, date: Date, vet: Vet) {
        guard store.createAppointment(ownerId: user.id, petId: pet.id, serviceId: svc.id, date: date, vetId: vet.id) != nil else {
            showAlert("Horario no disponible", "Alguien tomó ese horario hace un momento. Elige otro.")
            paint()
            return
        }
        let message = "\(svc.name) para \(pet.name)\n\(Fmt.fullText(date))\nVeterinario: \(vet.name)\nPrecio: \(svc.priceText)\n\nLa clínica confirmará tu cita pronto. Puedes ver el estado en la pestaña Citas."
        showAlert("¡Cita solicitada!", message) { [weak self] in
            guard let self = self else { return }
            Router.go(.misCitas, from: self)
        }
    }
}
