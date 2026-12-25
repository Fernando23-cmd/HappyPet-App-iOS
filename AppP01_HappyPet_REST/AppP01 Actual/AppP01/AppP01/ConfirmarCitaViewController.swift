//
//  ConfirmarCitaViewController.swift
//  AppP01
//
//  Paso final de "Solicitar cita": muestra el precio del servicio y deja elegir
//  qué veterinario atenderá a la mascota.
//

import UIKit

final class ConfirmarCitaViewController: UIViewController {

    private let pet: Pet
    private let service: Service
    private let date: Date
    private let vets: [Vet]
    private let recommendedId: String?
    private let onConfirm: (Vet) -> Void

    private var selectedId: String
    private var cards: [String: UIView] = [:]
    private var checks: [String: UIImageView] = [:]

    init(pet: Pet, service: Service, date: Date, vets: [Vet], recommendedId: String?, onConfirm: @escaping (Vet) -> Void) {
        self.pet = pet
        self.service = service
        self.date = date
        self.vets = vets
        self.recommendedId = recommendedId
        self.onConfirm = onConfirm
        self.selectedId = recommendedId ?? vets.first?.id ?? ""
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .pageSheet
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) no se usa en esta pantalla")
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return .portrait
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.cream

        let titleLabel = UI.label("Confirma tu cita", size: 22, bold: true, color: Theme.brown)
        view.addSubview(titleLabel)

        let scroll = UIScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.alwaysBounceVertical = true
        view.addSubview(scroll)

        let stack = UIStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 12
        scroll.addSubview(stack)

        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 26),
            titleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            titleLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            scroll.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 12),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 4),
            stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -30),
            stack.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor, constant: -24),
            stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -48)
        ])

        stack.addArrangedSubview(makeSummaryCard())

        stack.addArrangedSubview(UI.label("Elige tu veterinario", size: 13, bold: true, color: Theme.mid))
        for (index, vet) in vets.enumerated() {
            stack.addArrangedSubview(makeVetCard(vet, index: index))
        }
        paintSelection()

        let confirm = UI.button("Confirmar cita", bg: Theme.primary, fg: UIColor.white, height: 52, size: 16)
        confirm.addAction(UIAction { [weak self] _ in self?.confirm() }, for: .touchUpInside)
        stack.addArrangedSubview(confirm)

        let cancel = UI.button("Volver", bg: Theme.grayBg, fg: Theme.mid, height: 46, size: 15)
        cancel.addAction(UIAction { [weak self] _ in self?.dismiss(animated: true, completion: nil) }, for: .touchUpInside)
        stack.addArrangedSubview(cancel)
    }

    // MARK: - Resumen y precio

    private func makeSummaryCard() -> UIView {
        let card = UI.card()

        let petRow = UI.hstack([UI.icon("pawprint.fill", size: 16, tint: Theme.peach),
                                UI.label(pet.name + " · " + pet.species, size: 15, bold: true)], spacing: 10)
        let serviceRow = UI.hstack([UI.icon("cross.case.fill", size: 16, tint: Theme.peach),
                                    UI.label(service.name + " · " + "\(service.minutes) min", size: 14, color: Theme.mid)], spacing: 10)
        let dateRow = UI.hstack([UI.icon("calendar", size: 16, tint: Theme.peach),
                                 UI.label(Fmt.fullText(date), size: 14, color: Theme.mid)], spacing: 10)

        let priceCaption = UI.label("Precio del servicio", size: 14, bold: true, color: Theme.mid)
        let price = UI.label(service.priceText, size: 24, bold: true, color: Theme.primary)
        let priceRow = UI.hstack([priceCaption, UI.spacer(), price], spacing: 8)

        let content = UI.vstack([petRow, serviceRow, dateRow, UI.separator(), priceRow], spacing: 12)
        card.addSubview(content)
        content.pinEdges(to: card, insets: UIEdgeInsets(top: 18, left: 18, bottom: 18, right: 18))
        return card
    }

    // MARK: - Veterinarios

    private func makeVetCard(_ vet: Vet, index: Int) -> UIView {
        let card = UI.card()
        card.layer.borderColor = Theme.primary.cgColor

        let circle = UIView()
        circle.translatesAutoresizingMaskIntoConstraints = false
        circle.backgroundColor = index % 2 == 0 ? Theme.primary : Theme.peach
        circle.layer.cornerRadius = 24
        let ini = UI.label(vet.initials, size: 15, bold: true, color: UIColor.white)
        circle.addSubview(ini)
        NSLayoutConstraint.activate([
            circle.widthAnchor.constraint(equalToConstant: 48),
            circle.heightAnchor.constraint(equalToConstant: 48),
            ini.centerXAnchor.constraint(equalTo: circle.centerXAnchor),
            ini.centerYAnchor.constraint(equalTo: circle.centerYAnchor)
        ])

        let name = UI.label(vet.name, size: 16, bold: true)
        let specialty = UI.label(vet.specialty, size: 12, color: Theme.muted)
        var textViews: [UIView] = [name, specialty]
        if vet.id == recommendedId {
            let tag = UI.pill("Recomendado", bg: Theme.okBg, fg: Theme.okFg, size: 10)
            textViews.append(UI.hstack([tag, UI.spacer()], spacing: 6))
        }
        let texts = UI.vstack(textViews, spacing: 3)

        let check = UI.icon("circle", size: 24, tint: Theme.inactive)
        checks[vet.id] = check
        cards[vet.id] = card

        let row = UI.hstack([circle, texts, UI.spacer(), check], spacing: 12)
        card.addSubview(row)
        row.pinEdges(to: card, insets: UIEdgeInsets(top: 14, left: 14, bottom: 14, right: 14))

        let id = vet.id
        card.onTap { [weak self] in
            self?.selectedId = id
            self?.paintSelection()
        }
        return card
    }

    private func paintSelection() {
        for vet in vets {
            let selected = vet.id == selectedId
            cards[vet.id]?.layer.borderWidth = selected ? 2 : 0
            checks[vet.id]?.image = UIImage(systemName: selected ? "checkmark.circle.fill" : "circle")
            checks[vet.id]?.tintColor = selected ? Theme.primary : Theme.inactive
        }
    }

    // MARK: - Confirmar

    private func confirm() {
        guard let vet = vets.first(where: { $0.id == selectedId }) else { return }
        let handler = onConfirm
        dismiss(animated: true) { handler(vet) }
    }
}
//  ConfirmarCitaViewController.swift
//  AppP01
//
//  Created by XCODE on 12/12/26.
//

