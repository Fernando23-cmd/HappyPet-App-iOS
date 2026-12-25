//
//  UIKitHelpers.swift
//  AppP01
//
//  Utilidades de interfaz: búsqueda de vistas por identificador, gestos con closures,
//  etiquetas tipo "pill", lista con scroll y tarjetas con el mismo estilo del storyboard.
//

import UIKit

// MARK: - Gestos

final class ClosureTap: UITapGestureRecognizer {
    private var handler: () -> Void

    init(handler: @escaping () -> Void) {
        self.handler = handler
        super.init(target: nil, action: nil)
        addTarget(self, action: #selector(fire))
    }

    @objc private func fire() {
        handler()
    }
}

extension UIView {
    /// Busca una vista del storyboard por su accessibilityIdentifier.
    func firstView(withIdentifier id: String) -> UIView? {
        if accessibilityIdentifier == id { return self }
        for sub in subviews {
            if let found = sub.firstView(withIdentifier: id) { return found }
        }
        return nil
    }

    func allViews(withIdentifier id: String) -> [UIView] {
        var result: [UIView] = []
        if accessibilityIdentifier == id { result.append(self) }
        for sub in subviews { result.append(contentsOf: sub.allViews(withIdentifier: id)) }
        return result
    }

    /// Primer UIStackView encontrado en amplitud (el de la barra de pestañas).
    func shallowestStack() -> UIStackView? {
        var queue: [UIView] = subviews
        while !queue.isEmpty {
            let v = queue.removeFirst()
            if let s = v as? UIStackView { return s }
            queue.append(contentsOf: v.subviews)
        }
        return nil
    }

    func onTap(_ handler: @escaping () -> Void) {
        isUserInteractionEnabled = true
        for g in gestureRecognizers ?? [] {
            if g is ClosureTap { removeGestureRecognizer(g) }
        }
        addGestureRecognizer(ClosureTap(handler: handler))
    }

    func styleAsCard(radius: CGFloat = 24, background: UIColor = UIColor.white) {
        backgroundColor = background
        layer.cornerRadius = radius
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.08
        layer.shadowRadius = 10
        layer.shadowOffset = CGSize(width: 0, height: 4)
    }
}

// MARK: - Vistas propias

final class PaddedLabel: UILabel {
    var insets = UIEdgeInsets(top: 4, left: 10, bottom: 4, right: 10)

    override func drawText(in rect: CGRect) {
        super.drawText(in: rect.inset(by: insets))
    }

    override var intrinsicContentSize: CGSize {
        let s = super.intrinsicContentSize
        return CGSize(width: s.width + insets.left + insets.right, height: s.height + insets.top + insets.bottom)
    }
}

final class DashedView: UIView {
    private let shape = CAShapeLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        backgroundColor = UIColor.clear
        shape.strokeColor = Theme.peach.cgColor
        shape.fillColor = UIColor.clear.cgColor
        shape.lineWidth = 1.6
        shape.lineDashPattern = [6, 5]
        layer.addSublayer(shape)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        shape.frame = bounds
        shape.path = UIBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), cornerRadius: 24).cgPath
    }
}

// MARK: - Fábrica de componentes

enum UI {
    static func label(_ text: String, size: CGFloat, bold: Bool = false, color: UIColor = Theme.dark, lines: Int = 1) -> UILabel {
        let l = UILabel()
        l.translatesAutoresizingMaskIntoConstraints = false
        l.text = text
        l.font = bold ? UIFont.boldSystemFont(ofSize: size) : UIFont.systemFont(ofSize: size)
        l.textColor = color
        l.numberOfLines = lines
        return l
    }

    static func pill(_ text: String, bg: UIColor, fg: UIColor, size: CGFloat = 11) -> PaddedLabel {
        let l = PaddedLabel()
        l.translatesAutoresizingMaskIntoConstraints = false
        l.text = text
        l.font = UIFont.boldSystemFont(ofSize: size)
        l.textColor = fg
        l.backgroundColor = bg
        l.layer.cornerRadius = 11
        l.clipsToBounds = true
        l.setContentCompressionResistancePriority(UILayoutPriority.required, for: .horizontal)
        l.setContentHuggingPriority(UILayoutPriority.required, for: .horizontal)
        return l
    }

    static func icon(_ symbol: String, size: CGFloat, tint: UIColor) -> UIImageView {
        let iv = UIImageView(image: UIImage(systemName: symbol))
        iv.translatesAutoresizingMaskIntoConstraints = false
        iv.tintColor = tint
        iv.contentMode = .scaleAspectFit
        iv.widthAnchor.constraint(equalToConstant: size).isActive = true
        iv.heightAnchor.constraint(equalToConstant: size).isActive = true
        return iv
    }

    static func avatar(for pet: Pet, size: CGFloat) -> UIImageView {
        let iv = UIImageView(image: pet.image)
        iv.translatesAutoresizingMaskIntoConstraints = false
        iv.contentMode = .scaleAspectFill
        iv.clipsToBounds = true
        iv.layer.cornerRadius = size / 2
        iv.layer.borderWidth = 2
        iv.layer.borderColor = Theme.peach.cgColor
        iv.widthAnchor.constraint(equalToConstant: size).isActive = true
        iv.heightAnchor.constraint(equalToConstant: size).isActive = true
        return iv
    }

    static func button(_ title: String, bg: UIColor, fg: UIColor, height: CGFloat = 36, size: CGFloat = 14) -> UIButton {
        let b = UIButton(type: .system)
        b.translatesAutoresizingMaskIntoConstraints = false
        b.setTitle(title, for: .normal)
        b.setTitleColor(fg, for: .normal)
        b.titleLabel?.font = UIFont.boldSystemFont(ofSize: size)
        b.backgroundColor = bg
        b.layer.cornerRadius = height / 2
        b.heightAnchor.constraint(equalToConstant: height).isActive = true
        return b
    }

    static func card() -> UIView {
        let v = UIView()
        v.translatesAutoresizingMaskIntoConstraints = false
        v.styleAsCard()
        return v
    }

    static func hstack(_ views: [UIView], spacing: CGFloat = 8) -> UIStackView {
        let s = UIStackView(arrangedSubviews: views)
        s.translatesAutoresizingMaskIntoConstraints = false
        s.axis = .horizontal
        s.spacing = spacing
        s.alignment = .center
        return s
    }

    static func vstack(_ views: [UIView], spacing: CGFloat = 8) -> UIStackView {
        let s = UIStackView(arrangedSubviews: views)
        s.translatesAutoresizingMaskIntoConstraints = false
        s.axis = .vertical
        s.spacing = spacing
        s.alignment = .fill
        return s
    }

    static func spacer() -> UIView {
        let v = UIView()
        v.translatesAutoresizingMaskIntoConstraints = false
        v.setContentHuggingPriority(UILayoutPriority(1), for: .horizontal)
        v.setContentCompressionResistancePriority(UILayoutPriority(1), for: .horizontal)
        return v
    }

    static func separator() -> UIView {
        let v = UIView()
        v.translatesAutoresizingMaskIntoConstraints = false
        v.backgroundColor = Theme.line
        v.heightAnchor.constraint(equalToConstant: 1).isActive = true
        return v
    }

    /// Mensaje centrado para listas vacías.
    static func emptyState(_ text: String) -> UIView {
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false
        let icon = UI.icon("pawprint.fill", size: 34, tint: Theme.peach)
        let l = UI.label(text, size: 14, color: Theme.muted, lines: 0)
        l.textAlignment = .center
        container.addSubview(icon)
        container.addSubview(l)
        NSLayoutConstraint.activate([
            icon.topAnchor.constraint(equalTo: container.topAnchor, constant: 40),
            icon.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            l.topAnchor.constraint(equalTo: icon.bottomAnchor, constant: 12),
            l.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 24),
            l.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -24),
            l.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -20)
        ])
        return container
    }
}

extension UIView {
    /// Fija la vista a los bordes de otra con márgenes.
    func pinEdges(to other: UIView, insets: UIEdgeInsets) {
        translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            topAnchor.constraint(equalTo: other.topAnchor, constant: insets.top),
            leadingAnchor.constraint(equalTo: other.leadingAnchor, constant: insets.left),
            trailingAnchor.constraint(equalTo: other.trailingAnchor, constant: -insets.right),
            bottomAnchor.constraint(equalTo: other.bottomAnchor, constant: -insets.bottom)
        ])
    }
}

// MARK: - Lista con scroll

/// Reemplaza las tarjetas fijas del storyboard por una lista dinámica que hace scroll.
final class ListHost {
    let scroll = UIScrollView()
    let stack = UIStackView()

    init(parent: UIView, top: NSLayoutYAxisAnchor, topGap: CGFloat, bottom: NSLayoutYAxisAnchor, bottomGap: CGFloat) {
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.showsVerticalScrollIndicator = false
        scroll.alwaysBounceVertical = true
        scroll.keyboardDismissMode = .onDrag
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.backgroundColor = UIColor.clear
        parent.insertSubview(scroll, at: 0)

        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 14
        scroll.addSubview(stack)

        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: top, constant: topGap),
            scroll.leadingAnchor.constraint(equalTo: parent.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: parent.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: bottom, constant: -bottomGap),
            stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 8),
            stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -90),
            stack.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor, constant: -20),
            stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -40)
        ])
    }

    func setCards(_ views: [UIView], keepOffset: Bool = false) {
        for v in stack.arrangedSubviews {
            stack.removeArrangedSubview(v)
            v.removeFromSuperview()
        }
        for v in views { stack.addArrangedSubview(v) }
        if !keepOffset { scroll.setContentOffset(CGPoint.zero, animated: false) }
    }
}
