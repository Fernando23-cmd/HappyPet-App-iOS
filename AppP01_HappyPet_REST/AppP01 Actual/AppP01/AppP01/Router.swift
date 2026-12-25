//
//  Router.swift
//  AppP01
//
//  Navegación entre los 12 paneles del storyboard (cambia la pantalla raíz con una transición suave).
//

import UIKit

enum Screen: String {
    case login = "LoginViewController"
    case crearCuenta = "CrearCuentaViewController"
    case panelUsuario = "PanelUsuarioViewController"
    case solicitarCita = "SolicitarCitaViewController"
    case misCitas = "MisCitasViewController"
    case misMascotas = "MisMascotasViewController"
    case miPerfil = "MiPerfilViewController"
    case panelAdmin = "PanelAdminViewController"
    case gestionCitas = "GestionCitasViewController"
    case veterinarios = "VeterinariosViewController"
    case servicios = "ServiciosViewController"
    case pacientes = "PacientesViewController"
}

enum Router {
    /// Pantalla a la que vuelve "Solicitar cita" con la flecha de regreso.
    static var requestOrigin: Screen = .panelUsuario
    /// Datos opcionales para abrir "Solicitar cita" ya con mascota o servicio elegidos.
    static var requestPetId: String?
    static var requestServiceKeyword: String?

    static func go(_ screen: Screen, from controller: UIViewController?) {
        var window: UIWindow? = controller?.view.window
        if window == nil { window = activeWindow() }
        guard let win = window else { return }
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        let vc = storyboard.instantiateViewController(withIdentifier: screen.rawValue)
        vc.modalPresentationStyle = .fullScreen
        UIView.transition(with: win, duration: 0.25, options: UIView.AnimationOptions.transitionCrossDissolve, animations: {
            win.rootViewController = vc
        }, completion: nil)
    }

    private static func activeWindow() -> UIWindow? {
        for scene in UIApplication.shared.connectedScenes {
            if let ws = scene as? UIWindowScene {
                for w in ws.windows where w.isKeyWindow { return w }
                if let first = ws.windows.first { return first }
            }
        }
        return nil
    }

    /// Abre "Solicitar cita" recordando desde dónde se llegó.
    static func openRequest(from controller: BaseViewController, petId: String? = nil, serviceKeyword: String? = nil) {
        requestOrigin = controller.currentScreen
        requestPetId = petId
        requestServiceKeyword = serviceKeyword
        go(.solicitarCita, from: controller)
    }
}
