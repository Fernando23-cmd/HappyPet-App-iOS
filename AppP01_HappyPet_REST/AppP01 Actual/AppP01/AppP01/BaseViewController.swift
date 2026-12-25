//
//  BaseViewController.swift
//  AppP01
//
//  Clase base de todos los paneles: conecta la barra de pestañas, la campana, el menú del
//  administrador, el teclado y ofrece alertas y búsqueda de vistas por identificador.
//

import UIKit

struct SheetAction {
    let title: String
    let style: UIAlertAction.Style
    let handler: () -> Void

    init(_ title: String, style: UIAlertAction.Style = .default, handler: @escaping () -> Void) {
        self.title = title
        self.style = style
        self.handler = handler
    }
}

class BaseViewController: UIViewController, UITextFieldDelegate {

    var store: DataStore { return DataStore.shared }

    /// Cada panel indica quién es y a dónde lleva su barra inferior.
    var currentScreen: Screen { return .login }
    var tabDestinations: [Screen] { return [] }
    var requiresSession: Bool { return true }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return .portrait
    }

    // MARK: - Ciclo de vida

    override func viewDidLoad() {
        super.viewDidLoad()
        hideStaticPlaceholders()
        setupTabBar()
        setupHeaderButtons()

        let tap = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)

        NotificationCenter.default.addObserver(self, selector: #selector(keyboardChanged(_:)),
                                               name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(dataChanged),
                                               name: DataStore.didChange, object: nil)
    }

    /// Llegaron datos nuevos desde Firebase: la pantalla visible se vuelve a pintar sola.
    @objc private func dataChanged() {
        if isViewLoaded && view.window != nil { reload() }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if requiresSession && store.currentUser == nil {
            Router.go(.login, from: self)
            return
        }
        reload()
    }

    /// Los paneles redefinen este método para pintar los datos actuales.
    func reload() {}

    // MARK: - Búsqueda de vistas

    func find(_ id: String) -> UIView? {
        return view.firstView(withIdentifier: id)
    }

    func label(_ id: String) -> UILabel? {
        return view.firstView(withIdentifier: id) as? UILabel
    }

    func button(_ id: String) -> UIButton? {
        return view.firstView(withIdentifier: id) as? UIButton
    }

    func field(_ id: String) -> UITextField? {
        return view.firstView(withIdentifier: id) as? UITextField
    }

    func image(_ id: String) -> UIImageView? {
        return view.firstView(withIdentifier: id) as? UIImageView
    }

    func onTap(_ id: String, _ handler: @escaping () -> Void) {
        find(id)?.onTap(handler)
    }

    func onPress(_ id: String, _ handler: @escaping () -> Void) {
        guard let b = button(id) else { return }
        b.addAction(UIAction { _ in handler() }, for: .touchUpInside)
    }

    func hideStaticPlaceholders() {
        for v in view.allViews(withIdentifier: "hideMe") { v.isHidden = true }
    }

    // MARK: - Barra de pestañas, campana y menú

    private func setupTabBar() {
        guard let bar = find("tabBar"), let stack = bar.shallowestStack() else { return }
        let items = stack.arrangedSubviews
        for (i, item) in items.enumerated() where i < tabDestinations.count {
            let destination = tabDestinations[i]
            item.onTap { [weak self] in
                guard let self = self else { return }
                if destination != self.currentScreen { Router.go(destination, from: self) }
            }
        }
    }

    private func setupHeaderButtons() {
        find("btnBell")?.onTap { [weak self] in self?.showNotifications() }
        find("btnMenu")?.onTap { [weak self] in self?.showAdminMenu() }
    }

    func showNotifications() {
        var lines: [String] = []
        if let user = store.currentUser {
            if user.role == .admin {
                let pending = store.count(.pending)
                if pending > 0 { lines.append("• Tienes \(pending) cita(s) pendientes por revisar.") }
                let today = store.appointmentsToday().filter { $0.status.isActive }.count
                if today > 0 { lines.append("• Hoy hay \(today) cita(s) activas en la clínica.") }
            } else {
                for p in store.petsOf(user.id) where p.health == .vaccinePending {
                    lines.append("• Vacuna pendiente de \(p.name).")
                }
                if let next = store.nextAppointment(of: user.id), let pet = store.pet(next.petId), let svc = store.service(next.serviceId) {
                    lines.append("• Próxima cita: \(svc.name) de \(pet.name) — \(Fmt.whenText(next.date)).")
                }
                for a in store.appointmentsOf(user.id) where a.status == .confirmed {
                    if let pet = store.pet(a.petId), let svc = store.service(a.serviceId) {
                        lines.append("• \(svc.name) de \(pet.name) está confirmada.")
                    }
                }
                if !user.remindersOn { lines.append("\nLos recordatorios están desactivados (Perfil > Notificaciones).") }
            }
        }
        let message = lines.isEmpty ? "No tienes notificaciones nuevas." : lines.joined(separator: "\n")
        showAlert("Notificaciones", message)
    }

    func showAdminMenu() {
        var actions: [SheetAction] = []
        let entries: [(String, Screen)] = [("Panel principal", .panelAdmin), ("Gestión de citas", .gestionCitas),
                                           ("Pacientes", .pacientes), ("Servicios", .servicios), ("Veterinarios", .veterinarios)]
        for entry in entries {
            let screen = entry.1
            actions.append(SheetAction(entry.0) { [weak self] in
                guard let self = self else { return }
                if screen != self.currentScreen { Router.go(screen, from: self) }
            })
        }
        actions.append(SheetAction("Cerrar sesión", style: .destructive) { [weak self] in self?.confirmLogout() })
        showSheet(title: "HappyPet Admin", message: nil, actions: actions)
    }

    func confirmLogout() {
        showConfirm("Cerrar sesión", "¿Seguro que quieres salir de tu cuenta?", confirmTitle: "Cerrar sesión", destructive: true) { [weak self] in
            guard let self = self else { return }
            self.store.logout()
            Router.go(.login, from: self)
        }
    }

    // MARK: - Alertas

    func showAlert(_ title: String, _ message: String? = nil, okTitle: String = "Aceptar", completion: (() -> Void)? = nil) {
        let a = UIAlertController(title: title, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: okTitle, style: .default, handler: { _ in completion?() }))
        present(a, animated: true, completion: nil)
    }

    func showConfirm(_ title: String, _ message: String?, confirmTitle: String, destructive: Bool = false, onConfirm: @escaping () -> Void) {
        let a = UIAlertController(title: title, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "Cancelar", style: .cancel, handler: nil))
        a.addAction(UIAlertAction(title: confirmTitle, style: destructive ? .destructive : .default, handler: { _ in onConfirm() }))
        present(a, animated: true, completion: nil)
    }

    func showSheet(title: String?, message: String?, actions: [SheetAction]) {
        let sheet = UIAlertController(title: title, message: message, preferredStyle: .actionSheet)
        for item in actions {
            let handler = item.handler
            sheet.addAction(UIAlertAction(title: item.title, style: item.style, handler: { _ in handler() }))
        }
        sheet.addAction(UIAlertAction(title: "Cerrar", style: .cancel, handler: nil))
        if let pop = sheet.popoverPresentationController {
            pop.sourceView = view
            pop.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
            pop.permittedArrowDirections = []
        }
        present(sheet, animated: true, completion: nil)
    }

    func presentForm(_ form: FormViewController) {
        present(form, animated: true, completion: nil)
    }

    // MARK: - Utilidades

    func firstName(_ full: String) -> String {
        let parts = full.split(separator: " ")
        return parts.first.map { String($0) } ?? full
    }

    func applyPill(container: UIView?, label: UILabel?, text: String, style: StatusStyle) {
        container?.backgroundColor = style.bg
        label?.text = text
        label?.textColor = style.fg
    }

    // MARK: - Teclado

    @objc func dismissKeyboard() {
        view.endEditing(true)
    }

    var mainScroll: UIScrollView? {
        for sub in view.subviews {
            if let s = sub as? UIScrollView { return s }
        }
        return nil
    }

    @objc private func keyboardChanged(_ note: Notification) {
        guard let scroll = mainScroll else { return }
        guard let value = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue else { return }
        let local = view.convert(value.cgRectValue, from: nil)
        let overlap = max(0, view.bounds.maxY - local.minY)
        scroll.contentInset.bottom = overlap
        scroll.verticalScrollIndicatorInsets.bottom = overlap
    }

    func textFieldDidBeginEditing(_ textField: UITextField) {
        guard let scroll = mainScroll, textField.isDescendant(of: scroll) else { return }
        let rect = textField.convert(textField.bounds, to: scroll).insetBy(dx: 0, dy: -40)
        scroll.scrollRectToVisible(rect, animated: true)
    }

    /// Los paneles con campos de texto redefinen esto para saltar al siguiente campo o enviar.
    func onReturn(_ textField: UITextField) {}

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        onReturn(textField)
        return true
    }
}
