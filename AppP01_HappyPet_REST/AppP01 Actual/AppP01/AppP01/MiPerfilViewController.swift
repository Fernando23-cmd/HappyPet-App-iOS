//
//  MiPerfilViewController.swift
//  AppP01
//
//  Panel 7: perfil del cliente (datos personales, direcciones, notificaciones, ayuda y cierre de sesión).
//

import UIKit

final class MiPerfilViewController: BaseViewController {

    override var currentScreen: Screen { return .miPerfil }
    override var tabDestinations: [Screen] { return [.panelUsuario, .misCitas, .misMascotas, .miPerfil] }

    private var overlays: [UIButton] = []
    private let photoView = UIImageView()
    private var pendingEmail = ""

    override func viewDidLoad() {
        super.viewDidLoad()
        if let card = find("menuCard") {
            for i in 1...4 {
                let o = UIButton(type: .custom)
                o.backgroundColor = UIColor.clear
                card.addSubview(o)
                overlays.append(o)
                let row = i
                o.addAction(UIAction { [weak self] _ in self?.rowTapped(row) }, for: .touchUpInside)
            }
        }
        // Foto de perfil: se dibuja encima del círculo con las iniciales; al tocarlo se cambia.
        if let initialsLabel = label("lblInitials"), let circle = initialsLabel.superview {
            photoView.contentMode = .scaleAspectFill
            photoView.clipsToBounds = true
            photoView.isHidden = true
            photoView.isUserInteractionEnabled = false
            circle.addSubview(photoView)
            photoView.pinEdges(to: circle, insets: .zero)
            circle.clipsToBounds = true
            circle.onTap { [weak self] in self?.choosePhoto() }
        }
        onTap("btnEdit") { [weak self] in self?.showPersonalMenu() }
        onPress("btnLogout") { [weak self] in self?.confirmLogout() }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        photoView.layer.cornerRadius = photoView.bounds.height / 2
        guard let card = find("menuCard") else { return }
        for (i, o) in overlays.enumerated() {
            let n = i + 1
            guard let icon = find("row\(n)Icon"), let text = find("row\(n)Label"), let chev = find("row\(n)Chev") else { continue }
            let rect = icon.frame.union(text.frame).union(chev.frame)
            o.frame = CGRect(x: 0, y: rect.minY - 8, width: card.bounds.width, height: rect.height + 16)
            card.bringSubviewToFront(o)
        }
    }

    override func reload() {
        guard let user = store.currentUser else { return }
        label("lblName")?.text = user.name
        label("lblEmail")?.text = user.email
        label("lblInitials")?.text = initials(user.name)
        if let photo = user.photo {
            photoView.image = photo
            photoView.isHidden = false
            label("lblInitials")?.isHidden = true
        } else {
            photoView.image = nil
            photoView.isHidden = true
            label("lblInitials")?.isHidden = false
        }
        label("statPets")?.text = "\(store.petsOf(user.id).count)"
        let all = store.appointmentsOf(user.id)
        label("statAppts")?.text = "\(all.count)"
        let attended = all.filter { $0.status == .attended }.count
        label("statAttended")?.text = "\(attended)"
    }

    private func initials(_ name: String) -> String {
        var result = ""
        for w in name.split(separator: " ").prefix(2) {
            result += String(w.prefix(1)).uppercased()
        }
        return result.isEmpty ? "HP" : result
    }

    // MARK: - Filas del menú

    private func rowTapped(_ row: Int) {
        switch row {
        case 1: showPersonalMenu()
        case 2: editAddress()
        case 3: showNotificationSettings()
        default: showHelp()
        }
    }

    // MARK: - Información personal

    private func showPersonalMenu() {
        var actions: [SheetAction] = []
        actions.append(SheetAction("Cambiar foto de perfil") { [weak self] in self?.choosePhoto() })
        actions.append(SheetAction("Editar nombre y teléfono") { [weak self] in self?.editPersonalInfo() })
        actions.append(SheetAction("Cambiar correo electrónico") { [weak self] in self?.changeEmail() })
        actions.append(SheetAction("Cambiar contraseña") { [weak self] in self?.changePassword() })
        showSheet(title: "Información personal", message: nil, actions: actions)
    }

    private func choosePhoto() {
        guard let user = store.currentUser else { return }
        if user.photoBase64.isEmpty {
            pickProfilePhoto()
            return
        }
        var actions: [SheetAction] = []
        actions.append(SheetAction("Elegir otra foto") { [weak self] in self?.pickProfilePhoto() })
        actions.append(SheetAction("Quitar foto", style: .destructive) { [weak self] in
            guard let self = self, var current = self.store.currentUser else { return }
            current.photoBase64 = ""
            self.store.updateAccount(current)
            self.reload()
        })
        showSheet(title: "Foto de perfil", message: nil, actions: actions)
    }

    private func pickProfilePhoto() {
        PhotoPicker.present(from: self) { [weak self] base64 in
            guard let self = self, var user = self.store.currentUser else { return }
            user.photoBase64 = base64
            self.store.updateAccount(user)
            self.reload()
        }
    }

    private func changeEmail() {
        let fields: [FormField] = [
            FormField(key: "email", title: "Nuevo correo", placeholder: "nuevo@correo.com", kind: .email),
            FormField(key: "password", title: "Contraseña actual", placeholder: "Tu contraseña", kind: .secure)
        ]
        let form = FormViewController(title: "Cambiar correo", fields: fields, saveTitle: "Enviar confirmación",
                                      onSaveAsync: { [weak self] values, done in
            guard let self = self else { return }
            let mail = (values["email"] ?? "").lowercased()
            let password = values["password"] ?? ""
            let current = (self.store.currentUser?.email ?? "").lowercased()
            if !mail.contains("@") || !mail.contains(".") { done("Escribe un correo válido."); return }
            if mail == current { done("Ese ya es tu correo actual."); return }
            if password.isEmpty { done("Escribe tu contraseña actual para confirmar."); return }
            self.pendingEmail = mail
            self.store.changeEmail(newEmail: mail, currentPassword: password, completion: done)
        }, onSuccess: { [weak self] in
            guard let self = self else { return }
            self.showAlert("Revisa tu correo",
                           "Enviamos un enlace de confirmación a \(self.pendingEmail). Ábrelo para completar el cambio; después inicia sesión con tu nuevo correo.")
        })
        presentForm(form)
    }

    private func changePassword() {
        let fields: [FormField] = [
            FormField(key: "current", title: "Contraseña actual", placeholder: "Tu contraseña actual", kind: .secure),
            FormField(key: "new", title: "Nueva contraseña", placeholder: "Mínimo 6 caracteres", kind: .secure),
            FormField(key: "confirm", title: "Repite la nueva contraseña", placeholder: "Repite la contraseña", kind: .secure)
        ]
        let form = FormViewController(title: "Cambiar contraseña", fields: fields, saveTitle: "Actualizar contraseña",
                                      onSaveAsync: { [weak self] values, done in
            guard let self = self else { return }
            let current = values["current"] ?? ""
            let new = values["new"] ?? ""
            let confirm = values["confirm"] ?? ""
            if current.isEmpty { done("Escribe tu contraseña actual."); return }
            if new.count < 6 { done("La nueva contraseña debe tener al menos 6 caracteres."); return }
            if new != confirm { done("Las contraseñas nuevas no coinciden."); return }
            if new == current { done("La nueva contraseña debe ser distinta a la actual."); return }
            self.store.changePassword(current: current, new: new, completion: done)
        }, onSuccess: { [weak self] in
            self?.showAlert("Contraseña actualizada", "Desde ahora inicia sesión con tu nueva contraseña.")
        })
        presentForm(form)
    }

    private func editPersonalInfo() {
        guard var user = store.currentUser else { return }
        let fields: [FormField] = [
            FormField(key: "name", title: "Nombre completo", placeholder: "Tu nombre", value: user.name),
            FormField(key: "phone", title: "Teléfono", placeholder: "Ej. 987 654 321", value: user.phone, kind: .phone)
        ]
        let form = FormViewController(title: "Información personal", fields: fields) { [weak self] values in
            guard let self = self else { return nil }
            let name = values["name"] ?? ""
            let phone = values["phone"] ?? ""
            if name.count < 3 { return "Escribe tu nombre completo." }
            if !phone.isEmpty && phone.filter({ $0.isNumber }).count < 7 { return "El teléfono debe tener al menos 7 dígitos." }
            user.name = name
            user.phone = phone
            self.store.updateAccount(user)
            self.reload()
            return nil
        }
        presentForm(form)
    }

    private func editAddress() {
        guard var user = store.currentUser else { return }
        let fields: [FormField] = [
            FormField(key: "address", title: "Dirección principal", placeholder: "Calle, número, distrito", value: user.address)
        ]
        let form = FormViewController(title: "Mis direcciones", fields: fields) { [weak self] values in
            guard let self = self else { return nil }
            user.address = values["address"] ?? ""
            self.store.updateAccount(user)
            return nil
        }
        presentForm(form)
    }

    private func showNotificationSettings() {
        guard var user = store.currentUser else { return }
        let state = user.remindersOn ? "activados" : "desactivados"
        let message = "Los recordatorios de citas y vacunas están \(state)."
        let title = user.remindersOn ? "Desactivar recordatorios" : "Activar recordatorios"
        let action = SheetAction(title) { [weak self] in
            guard let self = self else { return }
            user.remindersOn.toggle()
            self.store.updateAccount(user)
            self.showAlert("Listo", user.remindersOn ? "Recordatorios activados." : "Recordatorios desactivados.")
        }
        showSheet(title: "Notificaciones y recordatorios", message: message, actions: [action])
    }

    private func showHelp() {
        var actions: [SheetAction] = []
        actions.append(SheetAction("Copiar correo de soporte") { [weak self] in
            UIPasteboard.general.string = "soporte@happypet.pe"
            self?.showAlert("Copiado", "El correo soporte@happypet.pe se copió al portapapeles.")
        })
        actions.append(SheetAction("Borrar mis mascotas y citas", style: .destructive) { [weak self] in
            guard let self = self else { return }
            self.showConfirm("Borrar mis datos", "Se eliminarán todas tus mascotas y tus citas. Esta acción no se puede deshacer.",
                             confirmTitle: "Borrar", destructive: true) {
                self.store.resetDemoData()
                self.reload()
            }
        })
        showSheet(title: "Ayuda y soporte",
                  message: "¿Necesitas ayuda? Escríbenos a soporte@happypet.pe o llámanos al (01) 555-0123, de lunes a sábado de 8:00 AM a 8:00 PM.",
                  actions: actions)
    }
}
