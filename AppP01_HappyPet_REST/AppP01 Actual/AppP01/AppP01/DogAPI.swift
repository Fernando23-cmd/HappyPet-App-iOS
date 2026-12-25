//
//  DogAPI.swift
//  AppP01
//
//  Consumo de una segunda API REST con URLSession: Dog CEO API (https://dog.ceo/dog-api/).
//  Es pública, gratuita y no necesita clave.
//
//  Endpoints que usa HappyPet:
//   • GET https://dog.ceo/api/breeds/list/all            -> lista de razas (formulario de mascotas)
//   • GET https://dog.ceo/api/breed/{raza}/images/random -> foto de la raza (si la mascota no tiene foto propia)
//

import UIKit

final class DogAPI {

    static let shared = DogAPI()

    struct Breed {
        let key: String      // como la entiende la API, por ejemplo "retriever/golden"
        let name: String     // como se muestra, por ejemplo "Golden Retriever"
    }

    enum APIError: Error {
        case badStatus(Int)
        case invalidData
    }

    private var breeds: [Breed] = []
    private var photos: [String: UIImage] = [:]
    private var pending: Set<String> = []
    private var failed: Set<String> = []

    private init() {}

    // MARK: - GET genérico

    private func get(_ url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 15
        print("[REST] GET " + url.absoluteString)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw APIError.invalidData }
        print("[REST] Respuesta HTTP \(http.statusCode)")
        guard (200..<300).contains(http.statusCode) else { throw APIError.badStatus(http.statusCode) }
        return data
    }

    // MARK: - Lista de razas

    /// Devuelve todas las razas (y sub-razas) de perro. La primera vez llama a la API; después usa la copia en memoria.
    func loadBreeds() async throws -> [Breed] {
        if !breeds.isEmpty { return breeds }
        guard let url = URL(string: "https://dog.ceo/api/breeds/list/all") else { throw APIError.invalidData }
        let data = try await get(url)
        let list = try DogAPI.parseBreeds(data)
        breeds = list
        print("[REST] \(list.count) razas recibidas")
        return list
    }

    /// La API responde: { "message": { "bulldog": ["boston", "english", "french"], "akita": [] }, "status": "success" }
    static func parseBreeds(_ data: Data) throws -> [Breed] {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let message = json["message"] as? [String: Any] else { throw APIError.invalidData }
        var list: [Breed] = []
        for (master, value) in message {
            list.append(Breed(key: master, name: title(master)))
            let subs = value as? [String] ?? []
            for sub in subs {
                list.append(Breed(key: master + "/" + sub, name: title(sub + " " + master)))
            }
        }
        list.sort { $0.name < $1.name }
        return list
    }

    static func title(_ text: String) -> String {
        var words: [String] = []
        for part in text.split(separator: " ") {
            words.append(String(part.prefix(1)).uppercased() + String(part.dropFirst()))
        }
        return words.joined(separator: " ")
    }

    /// Busca la clave de la API para un nombre escrito por el usuario ("Golden Retriever" -> "retriever/golden").
    static func matchKey(_ breedName: String, in list: [Breed]) -> String? {
        let wanted = breedName.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        if wanted.isEmpty { return nil }
        for b in list where b.name.lowercased() == wanted { return b.key }
        if let last = wanted.split(separator: " ").last {
            let word = String(last)
            for b in list where b.key == word { return b.key }
        }
        return nil
    }

    // MARK: - Foto de una raza

    /// Foto aleatoria de una raza: { "message": "https://images.dog.ceo/breeds/.../foto.jpg", "status": "success" }
    func randomPhotoURL(breedKey: String) async throws -> URL {
        guard let url = URL(string: "https://dog.ceo/api/breed/" + breedKey + "/images/random") else { throw APIError.invalidData }
        let data = try await get(url)
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let text = json["message"] as? String, let photo = URL(string: text) else { throw APIError.invalidData }
        return photo
    }

    /// Devuelve la foto de la raza si ya se descargó. Si no, la pide a la API en segundo plano y,
    /// cuando llega, avisa a las pantallas para que se vuelvan a pintar.
    func cachedPhoto(forBreed breed: String) -> UIImage? {
        let name = breed.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty { return nil }
        if let image = photos[name] { return image }
        if pending.contains(name) || failed.contains(name) { return nil }
        pending.insert(name)
        Task { await self.downloadPhoto(forBreed: name) }
        return nil
    }

    private func downloadPhoto(forBreed name: String) async {
        defer { pending.remove(name) }
        do {
            let all = try await loadBreeds()
            guard let key = DogAPI.matchKey(name, in: all) else {
                failed.insert(name)
                return
            }
            let photoURL = try await randomPhotoURL(breedKey: key)
            let (data, _) = try await URLSession.shared.data(from: photoURL)
            if let image = UIImage(data: data) {
                photos[name] = image
                NotificationCenter.default.post(name: DataStore.didChange, object: nil)
            } else {
                failed.insert(name)
            }
        } catch {
            failed.insert(name)
        }
    }
}
