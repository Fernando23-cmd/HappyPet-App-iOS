//
//  LoginViewController.swift
//  AppP01
//
//  Panel 1: inicio de sesión. Según el rol de la cuenta abre el panel del cliente o del administrador.
//

import UIKit

final class LoginViewController: BaseViewController {

    override var currentScreen: Screen { return .login }
    override var requiresSession: Bool { return false }

    private var passwordVisible = false

    override func viewDidLoad() {
        super.viewDidLoad()
        store.logout()

        field("txtEmail")?.delegate = self
        field("txtEmail")?.returnKeyType = .next
        field("txtEmail")?.autocapitalizationType = .none
        field("txtPassword")?.delegate = self
        field("txtPassword")?.returnKeyType = .go
        field("txtPassword")?.isSecureTextEntry = true

        image("btnEye")?.onTap { [weak self] in self?.togglePassword() }
        onPress("btnLogin") { [weak self] in self?.login() }
        onTap("lnkRegister") { [weak self] in
            guard let self = self else { return }
            Router.go(.crearCuenta, from: self)
        }
    }

    override func onReturn(_ textField: UITextField) {
        if textField === field("txtEmail") {
            field("txtPassword")?.becomeFirstResponder()
        } else {
            login()
        }
    }

    private func togglePassword() {
        passwordVisible.toggle()
        field("txtPassword")?.isSecureTextEntry = !passwordVisible
        image("btnEye")?.image = UIImage(systemName: passwordVisible ? "eye" : "eye.slash")
    }

    private func setBusy(_ busy: Bool) {
        button("btnLogin")?.isEnabled = !busy
        button("btnLogin")?.setTitle(busy ? "Ingresando..." : "Iniciar sesión", for: .normal)
    }

    private func login() {
        view.endEditing(true)
        let email = (field("txtEmail")?.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let password = field("txtPassword")?.text ?? ""

        if email.isEmpty || password.isEmpty {
            showAlert("Faltan datos", "Ingresa tu correo electrónico y tu contraseña.")
            return
        }
        setBusy(true)
        store.signIn(email: email, password: password) { [weak self] message in
            guard let self = self else { return }
            self.setBusy(false)
            if let message = message {
                self.showAlert("No pudimos iniciar sesión", message + "\n\nSi aún no tienes cuenta, toca \"Regístrate\".")
                return
            }
            if self.store.currentUser?.role == .admin {
                Router.go(.panelAdmin, from: self)
            } else {
                Router.go(.panelUsuario, from: self)
            }
        }
    }
}
