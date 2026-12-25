//
//  CrearCuentaViewController.swift
//  AppP01
//
//  Panel 2: registro de un nuevo cliente.
//

import UIKit

final class CrearCuentaViewController: BaseViewController {

    override var currentScreen: Screen { return .crearCuenta }
    override var requiresSession: Bool { return false }

    private var passwordVisible = false

    override func viewDidLoad() {
        super.viewDidLoad()
        for id in ["txtName", "txtEmail", "txtPhone", "txtPassword"] {
            field(id)?.delegate = self
        }
        field("txtName")?.autocapitalizationType = .words
        field("txtEmail")?.autocapitalizationType = .none
        field("txtPhone")?.keyboardType = .phonePad
        field("txtPassword")?.isSecureTextEntry = true
        field("txtPassword")?.returnKeyType = .done

        onTap("btnBack") { [weak self] in self?.goBack() }
        onTap("lnkLogin") { [weak self] in self?.goBack() }
        image("btnEye")?.onTap { [weak self] in self?.togglePassword() }
        onPress("btnRegister") { [weak self] in self?.register() }
    }

    private func goBack() {
        Router.go(.login, from: self)
    }

    override func onReturn(_ textField: UITextField) {
        let order = ["txtName", "txtEmail", "txtPhone", "txtPassword"]
        for (i, id) in order.enumerated() where field(id) === textField {
            if i + 1 < order.count {
                field(order[i + 1])?.becomeFirstResponder()
            } else {
                register()
            }
        }
    }

    private func togglePassword() {
        passwordVisible.toggle()
        field("txtPassword")?.isSecureTextEntry = !passwordVisible
        image("btnEye")?.image = UIImage(systemName: passwordVisible ? "eye" : "eye.slash")
    }

    private func register() {
        view.endEditing(true)
        let name = (field("txtName")?.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let email = (field("txtEmail")?.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let phone = (field("txtPhone")?.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let password = field("txtPassword")?.text ?? ""

        if name.count < 3 {
            showAlert("Revisa tu nombre", "Escribe tu nombre completo.")
            return
        }
        if !email.contains("@") || !email.contains(".") || email.contains(" ") {
            showAlert("Correo no válido", "Escribe un correo electrónico válido, por ejemplo nombre@correo.com.")
            return
        }
        if !phone.isEmpty && phone.filter({ $0.isNumber }).count < 7 {
            showAlert("Teléfono no válido", "El teléfono debe tener al menos 7 dígitos.")
            return
        }
        if password.count < 6 {
            showAlert("Contraseña muy corta", "Tu contraseña debe tener al menos 6 caracteres.")
            return
        }
        setBusy(true)
        store.register(name: name, email: email, phone: phone, password: password) { [weak self] message in
            guard let self = self else { return }
            self.setBusy(false)
            if let message = message {
                self.showAlert("No se pudo crear la cuenta", message)
                return
            }
            let first = self.firstName(name)
            self.showAlert("¡Cuenta creada!", "Bienvenido(a) a HappyPet, \(first).") { [weak self] in
                guard let self = self else { return }
                Router.go(.panelUsuario, from: self)
            }
        }
    }

    private func setBusy(_ busy: Bool) {
        button("btnRegister")?.isEnabled = !busy
        button("btnRegister")?.setTitle(busy ? "Creando cuenta..." : "Registrarse", for: .normal)
    }
}
