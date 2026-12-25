//
//  FirestoreREST.swift
//  AppP01
//
//  Consumo de una API REST con URLSession: la API REST de Cloud Firestore (Google).
//  Aquí se descarga el catálogo de servicios con una petición HTTPS GET y se convierte
//  el JSON a objetos `Service`. No usa el SDK de Firebase para leer los datos.
//
//  Endpoint:
//  GET https://firestore.googleapis.com/v1/projects/{PROJECT_ID}/databases/(default)/documents/services
//

import Foundation
import FirebaseAuth

enum FirestoreREST {

    enum RESTError: Error {
        case missingConfig
        case badURL
        case badStatus(Int)
        case invalidData

        var message: String {
            switch self {
            case .missingConfig: return "No se encontró GoogleService-Info.plist."
            case .badURL: return "La dirección de la API no es válida."
            case .badStatus(let code): return "La API respondió con el código HTTP \(code)."
            case .invalidData: return "La respuesta de la API no tiene el formato esperado."
            }
        }
    }

    // MARK: - Configuración

    /// Lee el PROJECT_ID y el API_KEY del archivo GoogleService-Info.plist (los mismos de Firebase).
    private static func firebaseConfig() -> (projectId: String, apiKey: String)? {
        guard let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
              let dict = NSDictionary(contentsOfFile: path),
              let projectId = dict["PROJECT_ID"] as? String,
              let apiKey = dict["API_KEY"] as? String else { return nil }
        return (projectId, apiKey)
    }

    /// Token de la sesión iniciada: se envía en el encabezado Authorization para que las reglas de Firestore lo reconozcan.
    private static func idToken() async -> String? {
        guard let user = Auth.auth().currentUser else { return nil }
        return await withCheckedContinuation { continuation in
            user.getIDToken { token, _ in
                continuation.resume(returning: token)
            }
        }
    }

    // MARK: - Petición GET

    /// Descarga los servicios (nombre, duración, precio, ícono y estado) con una petición REST.
    static func fetchServices() async throws -> [Service] {
        guard let config = firebaseConfig() else { throw RESTError.missingConfig }

        let base = "https://firestore.googleapis.com/v1/projects/\(config.projectId)/databases/(default)/documents/services"
        guard let url = URL(string: base + "?pageSize=100&key=" + config.apiKey) else { throw RESTError.badURL }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 15
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let bundleId = Bundle.main.bundleIdentifier {
            request.setValue(bundleId, forHTTPHeaderField: "X-Ios-Bundle-Identifier")
        }
        if let token = await idToken() {
            request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
        }

        print("[REST] GET firestore.googleapis.com/.../documents/services")
        let (data, response) = try await URLSession.shared.data(for: request)

        guard let http = response as? HTTPURLResponse else { throw RESTError.invalidData }
        print("[REST] Respuesta HTTP \(http.statusCode) (\(data.count) bytes)")
        guard (200..<300).contains(http.statusCode) else { throw RESTError.badStatus(http.statusCode) }

        let list = try parseServices(data)
        print("[REST] \(list.count) servicio(s) recibido(s)")
        return list
    }

    // MARK: - Conversión del JSON

    /// Firestore devuelve cada campo con su tipo, por ejemplo:
    /// { "documents": [ { "fields": { "name": { "stringValue": "Consulta general" },
    ///                                "minutes": { "integerValue": "30" },
    ///                                "price": { "doubleValue": 50 },
    ///                                "active": { "booleanValue": true } } } ] }
    static func parseServices(_ data: Data) throws -> [Service] {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw RESTError.invalidData
        }
        let documents = json["documents"] as? [[String: Any]] ?? []      // si la colección está vacía no hay "documents"
        var list: [Service] = []
        for doc in documents {
            guard let fields = doc["fields"] as? [String: Any] else { continue }
            guard let id = stringValue(fields, "id"), let name = stringValue(fields, "name") else { continue }
            let service = Service(id: id, name: name,
                                  minutes: integerValue(fields, "minutes") ?? 30,
                                  price: numberValue(fields, "price") ?? 0,
                                  active: boolValue(fields, "active") ?? true,
                                  icon: stringValue(fields, "icon") ?? "pawprint.fill")
            list.append(service)
        }
        return list.sorted { $0.id < $1.id }
    }

    private static func stringValue(_ fields: [String: Any], _ key: String) -> String? {
        return (fields[key] as? [String: Any])?["stringValue"] as? String
    }

    private static func boolValue(_ fields: [String: Any], _ key: String) -> Bool? {
        return (fields[key] as? [String: Any])?["booleanValue"] as? Bool
    }

    /// Los enteros llegan como texto ("30"); por eso se convierten con Int(...).
    private static func integerValue(_ fields: [String: Any], _ key: String) -> Int? {
        guard let value = fields[key] as? [String: Any] else { return nil }
        if let text = value["integerValue"] as? String { return Int(text) }
        if let number = value["integerValue"] as? NSNumber { return number.intValue }
        if let number = value["doubleValue"] as? NSNumber { return number.intValue }
        return nil
    }

    private static func numberValue(_ fields: [String: Any], _ key: String) -> Double? {
        guard let value = fields[key] as? [String: Any] else { return nil }
        if let number = value["doubleValue"] as? NSNumber { return number.doubleValue }
        if let text = value["integerValue"] as? String { return Double(text) }
        if let number = value["integerValue"] as? NSNumber { return number.doubleValue }
        return nil
    }
}
