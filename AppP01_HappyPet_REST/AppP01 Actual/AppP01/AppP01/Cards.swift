//
//  Cards.swift
//  AppP01
//
//  Tarjetas dinámicas con el mismo estilo del diseño del storyboard
//  (citas, mascotas, servicios, veterinarios y pacientes).
//

import UIKit

struct CardButton {
    enum Style {
        case green
        case red
        case primary
        case ghostRed
    }

    let title: String
    let style: Style
    let handler: () -> Void

    init(_ title: String, _ style: Style, _ handler: @escaping () -> Void) {
        self.title = title
        self.style = style
        self.handler = handler
    }
}

enum Cards {

    private static func makeButton(_ cb: CardButton) -> UIButton {
        var bg = Theme.okBg
        var fg = Theme.okFg
        switch cb.style {
        case .green: bg = Theme.okBg; fg = Theme.okFg
        case .red: bg = Theme.badBg; fg = Theme.badFg
        case .primary: bg = Theme.primary; fg = UIColor.white
        case .ghostRed: bg = Theme.grayBg; fg = Theme.badFg
        }
        let b = UI.button(cb.title, bg: bg, fg: fg, height: 34, size: 14)
        let handler = cb.handler
        b.addAction(UIAction { _ in handler() }, for: .touchUpInside)
        return b
    }

    // MARK: - Cita (cliente)

    static func clientAppointment(_ a: Appointment, onTap: @escaping () -> Void) -> UIView {
        let store = DataStore.shared
        let style = a.status.style
        let card = UI.card()

        let block = UIView()
        block.translatesAutoresizingMaskIntoConstraints = false
        block.backgroundColor = style.bg
        block.layer.cornerRadius = 18
        let month = UI.label(Fmt.monthShort(a.date), size: 11, bold: true, color: style.fg)
        let day = UI.label(Fmt.dayNumber(a.date), size: 24, bold: true, color: a.status == .attended ? Theme.dark : style.fg)
        let dateStack = UI.vstack([month, day], spacing: 0)
        dateStack.alignment = .center
        block.addSubview(dateStack)
        NSLayoutConstraint.activate([
            dateStack.centerXAnchor.constraint(equalTo: block.centerXAnchor),
            dateStack.centerYAnchor.constraint(equalTo: block.centerYAnchor)
        ])

        let serviceName = store.service(a.serviceId)?.name ?? "Servicio"
        var petText = "—"
        if let p = store.pet(a.petId) { petText = p.name + " · " + p.breed }
        let vetName = store.vet(a.vetId)?.name ?? "Por asignar"

        let title = UI.label(serviceName, size: 16, bold: true)
        let sub = UI.label(petText, size: 13, color: Theme.muted)
        let clock = UI.icon("clock", size: 13, tint: Theme.muted)
        let timeLabel = UI.label(Fmt.time(a.date) + " · " + vetName, size: 12, color: Theme.mid)
        let timeRow = UI.hstack([clock, timeLabel], spacing: 5)
        let text = UI.vstack([title, sub, timeRow], spacing: 4)
        let pill = UI.pill(a.status.title, bg: style.bg, fg: style.fg)

        card.addSubview(block)
        card.addSubview(text)
        card.addSubview(pill)
        NSLayoutConstraint.activate([
            block.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
            block.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            block.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -16),
            block.widthAnchor.constraint(equalToConstant: 58),
            block.heightAnchor.constraint(equalToConstant: 68),
            text.leadingAnchor.constraint(equalTo: block.trailingAnchor, constant: 14),
            text.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            text.bottomAnchor.constraint(lessThanOrEqualTo: card.bottomAnchor, constant: -16),
            text.trailingAnchor.constraint(lessThanOrEqualTo: pill.leadingAnchor, constant: -8),
            pill.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),
            pill.topAnchor.constraint(equalTo: card.topAnchor, constant: 14)
        ])
        card.onTap(onTap)
        return card
    }

    // MARK: - Cita (administrador)

    static func adminAppointment(_ a: Appointment, buttons: [CardButton], onTap: (() -> Void)?) -> UIView {
        let store = DataStore.shared
        let style = a.status.style
        let card = UI.card()

        let timePill = UI.pill(Fmt.time(a.date) + " · " + a.status.title, bg: style.bg, fg: style.fg, size: 11)
        let serviceName = store.service(a.serviceId)?.name ?? "Servicio"
        let servicePill = UI.pill(serviceName, bg: Theme.badBg, fg: Theme.brown, size: 11)
        let row1 = UI.hstack([timePill, UI.spacer(), servicePill], spacing: 8)

        var petName = "Mascota"
        var breed = ""
        var ownerName = "Cliente"
        if let p = store.pet(a.petId) {
            petName = p.name
            breed = p.breed
        }
        if let o = store.account(a.ownerId) { ownerName = o.name }
        let nameText = NSMutableAttributedString(string: petName, attributes: [
            .font: UIFont.boldSystemFont(ofSize: 17), .foregroundColor: Theme.dark])
        if !breed.isEmpty {
            nameText.append(NSAttributedString(string: "  (" + breed + ")", attributes: [
                .font: UIFont.systemFont(ofSize: 13), .foregroundColor: Theme.muted]))
        }
        let nameLabel = UILabel()
        nameLabel.translatesAutoresizingMaskIntoConstraints = false
        nameLabel.attributedText = nameText

        let person = UI.icon("person", size: 14, tint: Theme.muted)
        let ownerLabel = UI.label(ownerName, size: 13, color: Theme.mid)
        let cal = UI.icon("calendar", size: 14, tint: Theme.muted)
        let dateLabel = UI.label(Fmt.dayShort(a.date), size: 13, color: Theme.mid)
        let row3 = UI.hstack([person, ownerLabel, UI.spacer(), cal, dateLabel], spacing: 6)

        var rows: [UIView] = [row1, nameLabel, row3]

        if !buttons.isEmpty {
            var views: [UIView] = []
            for cb in buttons { views.append(makeButton(cb)) }
            let bar = UI.hstack(views, spacing: 10)
            bar.distribution = .fillEqually
            bar.alignment = .fill
            rows.append(bar)
        } else if a.status == .attended {
            rows.append(UI.hstack([UI.icon("checkmark", size: 14, tint: Theme.okFg),
                                   UI.label("Atención finalizada", size: 14, bold: true, color: Theme.okFg)], spacing: 6))
        } else if a.status == .rejected || a.status == .cancelled {
            let text = a.status == .rejected ? "Cita rechazada" : "Cita cancelada"
            rows.append(UI.hstack([UI.icon("xmark", size: 14, tint: Theme.badFg),
                                   UI.label(text, size: 14, bold: true, color: Theme.badFg)], spacing: 6))
        }

        let stack = UI.vstack(rows, spacing: 10)
        card.addSubview(stack)
        stack.pinEdges(to: card, insets: UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16))
        if let tap = onTap { card.onTap(tap) }
        return card
    }

    // MARK: - Mascota (cliente)

    static func petCard(_ p: Pet, nextText: String?, onTap: @escaping () -> Void) -> UIView {
        let card = UI.card()
        let avatar = UI.avatar(for: p, size: 64)

        let nameLabel = UI.label(p.name, size: 18, bold: true)
        let pill = UI.pill(p.health.title, bg: p.health.style.bg, fg: p.health.style.fg, size: 10)
        let chevron = UI.icon("chevron.right", size: 14, tint: Theme.inactive)
        let topRow = UI.hstack([nameLabel, pill, UI.spacer(), chevron], spacing: 8)
        let info = UI.label(p.info, size: 13, color: Theme.muted)

        var chipViews: [UIView] = []
        for c in [p.age, p.sex, p.weight] where !c.isEmpty {
            let chip = UI.pill(c, bg: Theme.peachLight, fg: Theme.brown, size: 11)
            chip.layer.cornerRadius = 12
            chipViews.append(chip)
        }
        chipViews.append(UI.spacer())
        let chips = UI.hstack(chipViews, spacing: 8)

        let right = UI.vstack([topRow, info, chips], spacing: 6)
        card.addSubview(avatar)
        card.addSubview(right)

        let nextRow = UI.hstack([UI.icon("calendar", size: 14, tint: Theme.brown),
                                 UI.label(nextText ?? "Sin citas programadas", size: 12, bold: true, color: Theme.mid)], spacing: 6)
        let bottom = UI.vstack([UI.separator(), nextRow], spacing: 10)
        card.addSubview(bottom)

        NSLayoutConstraint.activate([
            avatar.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            avatar.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            right.leadingAnchor.constraint(equalTo: avatar.trailingAnchor, constant: 14),
            right.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            right.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            bottom.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            bottom.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            bottom.topAnchor.constraint(greaterThanOrEqualTo: avatar.bottomAnchor, constant: 12),
            bottom.topAnchor.constraint(greaterThanOrEqualTo: right.bottomAnchor, constant: 12),
            bottom.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -14)
        ])
        card.onTap(onTap)
        return card
    }

    /// Tarjeta con borde punteado para "Registrar nueva mascota".
    static func addCard(_ text: String, onTap: @escaping () -> Void) -> UIView {
        let card = DashedView()
        card.translatesAutoresizingMaskIntoConstraints = false
        let circle = UIView()
        circle.translatesAutoresizingMaskIntoConstraints = false
        circle.backgroundColor = Theme.peachLight
        circle.layer.cornerRadius = 18
        let plus = UI.icon("plus", size: 18, tint: Theme.brown)
        circle.addSubview(plus)
        let label = UI.label(text, size: 14, bold: true, color: Theme.brown)
        let stack = UI.vstack([circle, label], spacing: 8)
        stack.alignment = .center
        card.addSubview(stack)
        NSLayoutConstraint.activate([
            circle.widthAnchor.constraint(equalToConstant: 36),
            circle.heightAnchor.constraint(equalToConstant: 36),
            plus.centerXAnchor.constraint(equalTo: circle.centerXAnchor),
            plus.centerYAnchor.constraint(equalTo: circle.centerYAnchor),
            stack.centerXAnchor.constraint(equalTo: card.centerXAnchor),
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 18),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -18)
        ])
        card.onTap(onTap)
        return card
    }

    // MARK: - Servicio (administrador)

    static func serviceCard(_ s: Service, onTap: @escaping () -> Void, onToggle: @escaping () -> Void) -> UIView {
        let card = UI.card()
        var bg = Theme.peachLight
        var fg = Theme.brown
        switch s.icon {
        case "heart": bg = Theme.badBg; fg = UIColor(hex: 0xE0629F)
        case "syringe": bg = Theme.okBg; fg = Theme.okFg
        case "drop": bg = UIColor(hex: 0xE1F0FF); fg = UIColor(hex: 0x3D8BD9)
        case "checkmark.shield": bg = Theme.pendingBg; fg = Theme.pendingFg
        default: break
        }
        let box = UIView()
        box.translatesAutoresizingMaskIntoConstraints = false
        box.backgroundColor = bg
        box.layer.cornerRadius = 16
        let symbol = UI.icon(s.icon, size: 24, tint: fg)
        box.addSubview(symbol)
        NSLayoutConstraint.activate([
            box.widthAnchor.constraint(equalToConstant: 48),
            box.heightAnchor.constraint(equalToConstant: 48),
            symbol.centerXAnchor.constraint(equalTo: box.centerXAnchor),
            symbol.centerYAnchor.constraint(equalTo: box.centerYAnchor)
        ])

        let name = UI.label(s.name, size: 16, bold: true)
        let duration = UI.hstack([UI.icon("clock", size: 13, tint: Theme.muted), UI.label(s.durationText, size: 12, color: Theme.muted)], spacing: 5)
        let texts = UI.vstack([name, duration], spacing: 4)

        let price = UI.label(s.priceText, size: 16, bold: true, color: Theme.brown)
        price.textAlignment = .right
        let pill = UI.pill(s.active ? "Activo" : "Inactivo", bg: s.active ? Theme.okBg : Theme.grayBg,
                           fg: s.active ? Theme.okFg : Theme.mid, size: 10)
        pill.onTap(onToggle)
        let right = UI.vstack([price, pill], spacing: 6)
        right.alignment = .trailing

        let row = UI.hstack([box, texts, UI.spacer(), right], spacing: 14)
        card.addSubview(row)
        row.pinEdges(to: card, insets: UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16))
        card.onTap(onTap)
        return card
    }

    // MARK: - Veterinario (administrador)

    static func vetCard(_ v: Vet, index: Int, appointmentsToday: Int, onToggle: @escaping (Bool) -> Void,
                        onShift: @escaping () -> Void, onDay: @escaping (Int) -> Void) -> UIView {
        let card = UI.card()

        let avatar = UIView()
        avatar.translatesAutoresizingMaskIntoConstraints = false
        avatar.backgroundColor = index % 2 == 0 ? Theme.primary : Theme.peach
        avatar.layer.cornerRadius = 26
        let ini = UI.label(v.initials, size: 17, bold: true, color: UIColor.white)
        avatar.addSubview(ini)
        NSLayoutConstraint.activate([
            avatar.widthAnchor.constraint(equalToConstant: 52),
            avatar.heightAnchor.constraint(equalToConstant: 52),
            ini.centerXAnchor.constraint(equalTo: avatar.centerXAnchor),
            ini.centerYAnchor.constraint(equalTo: avatar.centerYAnchor)
        ])

        let name = UI.label(v.name, size: 16, bold: true)
        let spec = UI.label(v.specialty, size: 12, color: Theme.muted)
        let names = UI.vstack([name, spec], spacing: 2)

        let toggle = UISwitch()
        toggle.translatesAutoresizingMaskIntoConstraints = false
        toggle.isOn = v.active
        toggle.onTintColor = Theme.okFg
        toggle.addAction(UIAction { [weak toggle] _ in onToggle(toggle?.isOn ?? false) }, for: .valueChanged)
        let top = UI.hstack([avatar, names, UI.spacer(), toggle], spacing: 12)

        let shiftLabel = UI.label("Turno: " + v.shiftText, size: 13, bold: true, color: Theme.dark)
        let shiftRow = UI.hstack([UI.icon("clock", size: 15, tint: Theme.brown), shiftLabel, UI.spacer(),
                                  UI.icon("chevron.right", size: 12, tint: Theme.inactive)], spacing: 8)
        shiftRow.onTap(onShift)

        let countRow = UI.hstack([UI.icon("calendar", size: 15, tint: Theme.brown),
                                  UI.label("\(appointmentsToday) cita(s) hoy", size: 13, bold: true, color: Theme.dark)], spacing: 8)

        let letters = ["L", "M", "X", "J", "V", "S", "D"]
        var dayButtons: [UIView] = []
        for i in 0..<7 {
            let on = i < v.days.count ? v.days[i] : false
            let b = UIButton(type: .system)
            b.translatesAutoresizingMaskIntoConstraints = false
            b.setTitle(letters[i], for: .normal)
            b.titleLabel?.font = UIFont.boldSystemFont(ofSize: 12)
            b.setTitleColor(on ? UIColor.white : Theme.inactive, for: .normal)
            b.backgroundColor = on ? Theme.primary : Theme.grayBg
            b.layer.cornerRadius = 15
            b.widthAnchor.constraint(equalToConstant: 30).isActive = true
            b.heightAnchor.constraint(equalToConstant: 30).isActive = true
            let day = i
            b.addAction(UIAction { _ in onDay(day) }, for: .touchUpInside)
            dayButtons.append(b)
        }
        let days = UI.hstack(dayButtons, spacing: 0)
        days.distribution = .equalSpacing
        let daysTitle = UI.label("Días de atención", size: 12, color: Theme.muted)

        let stack = UI.vstack([top, UI.separator(), shiftRow, countRow, daysTitle, days], spacing: 10)
        card.addSubview(stack)
        stack.pinEdges(to: card, insets: UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16))
        return card
    }

    // MARK: - Paciente (administrador)

    static func patientCard(_ p: Pet, ownerName: String, onTap: @escaping () -> Void) -> UIView {
        let card = UI.card()
        let avatar = UI.avatar(for: p, size: 52)

        let nameText = NSMutableAttributedString(string: p.name, attributes: [
            .font: UIFont.boldSystemFont(ofSize: 16), .foregroundColor: Theme.dark])
        nameText.append(NSAttributedString(string: "  (" + ownerName + ")", attributes: [
            .font: UIFont.systemFont(ofSize: 12), .foregroundColor: Theme.muted]))
        let nameLabel = UILabel()
        nameLabel.translatesAutoresizingMaskIntoConstraints = false
        nameLabel.attributedText = nameText
        nameLabel.numberOfLines = 1
        nameLabel.lineBreakMode = .byTruncatingTail

        let info = UI.label(p.info, size: 12, color: Theme.mid)
        let pill = UI.pill(p.health.title, bg: p.health.style.bg, fg: p.health.style.fg, size: 10)
        let texts = UI.vstack([nameLabel, info, pill], spacing: 4)
        texts.alignment = .leading

        let history = UI.label("Ver historial", size: 12, bold: true, color: Theme.brown)
        history.setContentHuggingPriority(UILayoutPriority.required, for: .horizontal)
        history.setContentCompressionResistancePriority(UILayoutPriority.required, for: .horizontal)
        let right = UI.hstack([history, UI.icon("chevron.right", size: 13, tint: Theme.brown)], spacing: 4)

        let row = UI.hstack([avatar, texts, UI.spacer(), right], spacing: 12)
        card.addSubview(row)
        row.pinEdges(to: card, insets: UIEdgeInsets(top: 14, left: 14, bottom: 14, right: 16))
        card.onTap(onTap)
        return card
    }
}
