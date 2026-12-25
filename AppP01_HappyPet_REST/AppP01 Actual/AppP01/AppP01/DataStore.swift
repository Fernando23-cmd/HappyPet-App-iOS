//
//  DataStore.swift
//  AppP01
//
//  Almacén de datos local (UserDefaults + JSON).
//  Más adelante se puede reemplazar por Firebase cambiando solo este archivo.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore

/// Traduce los errores de Firebase Authentication a mensajes claros en español.
nonisolated func friendlyAuthMessage(_ error: Error) -> String {
    let code = (error as NSError).code
    switch code {
    case 17004, 17009, 17011: return "El correo o la contraseña no son correctos."
    case 17007: return "Ya existe una cuenta con ese correo."
    case 17008: return "El correo electrónico no es válido."
    case 17026: return "La contraseña es muy débil (mínimo 6 caracteres)."
    case 17020: return "No hay conexión a internet. Revisa tu red e inténtalo de nuevo."
    case 17010: return "Demasiados intentos. Espera un momento e inténtalo otra vez."
    case 17014: return "Por seguridad, cierra sesión, vuelve a entrar e inténtalo de nuevo."
    case 17006: return "Esta acción no está habilitada en tu proyecto de Firebase."
    default: return "No se pudo completar la acción (código \(code))."
    }
}

/// Mensaje cuando falla la verificación de la contraseña actual.
nonisolated func reauthMessage(_ error: Error) -> String {
    let code = (error as NSError).code
    if code == 17004 || code == 17009 { return "La contraseña actual no es correcta." }
    return friendlyAuthMessage(error)
}

final class DataStore {

    static let shared = DataStore()

    /// Se publica cada vez que llegan datos nuevos desde Firestore (las pantallas se actualizan solas).
    static let didChange = Notification.Name("HappyPetDataDidChange")

    /// Correos que entran como administrador (el usuario se crea en Firebase > Authentication).
    static let adminEmails: [String] = ["admin@happypet.com"]

    private let db = Firestore.firestore()
    private var listeners: [ListenerRegistration] = []
    private var configLoaded = false
    private var servicesLoaded = false
    private var vetsLoaded = false
    private var catalogSeeded = true

    var accounts: [Account] = []
    var pets: [Pet] = []
    var services: [Service] = []
    var vets: [Vet] = []
    var appointments: [Appointment] = []
    var clinicOpen: Bool = true
    var currentUserId: String?

    private init() {}

    // MARK: - Conversión a / desde Firestore

    private static func accountDict(_ a: Account) -> [String: Any] {
        return ["id": a.id, "name": a.name, "email": a.email, "phone": a.phone, "role": a.role.rawValue,
                "address": a.address, "remindersOn": a.remindersOn, "photo": a.photoBase64]
    }

    private static func account(from d: [String: Any], id: String) -> Account? {
        guard let name = d["name"] as? String, let email = d["email"] as? String else { return nil }
        let role = Role(rawValue: d["role"] as? String ?? "client") ?? .client
        return Account(id: id, name: name, email: email, phone: d["phone"] as? String ?? "", password: "", role: role,
                       address: d["address"] as? String ?? "", remindersOn: d["remindersOn"] as? Bool ?? true,
                       photoBase64: d["photo"] as? String ?? "")
    }

    private static func petDict(_ p: Pet) -> [String: Any] {
        return ["id": p.id, "ownerId": p.ownerId, "name": p.name, "species": p.species, "breed": p.breed,
                "age": p.age, "sex": p.sex, "weight": p.weight, "health": p.health.rawValue, "photo": p.photoBase64]
    }

    private static func pet(from d: [String: Any]) -> Pet? {
        guard let id = d["id"] as? String, let owner = d["ownerId"] as? String, let name = d["name"] as? String else { return nil }
        return Pet(id: id, ownerId: owner, name: name, species: d["species"] as? String ?? "Perro",
                   breed: d["breed"] as? String ?? "", age: d["age"] as? String ?? "", sex: d["sex"] as? String ?? "Macho",
                   weight: d["weight"] as? String ?? "", health: PetHealth(rawValue: d["health"] as? String ?? "healthy") ?? .healthy,
                   photoBase64: d["photo"] as? String ?? "")
    }

    private static func serviceDict(_ s: Service) -> [String: Any] {
        return ["id": s.id, "name": s.name, "minutes": s.minutes, "price": s.price, "active": s.active, "icon": s.icon]
    }

    private static func service(from d: [String: Any]) -> Service? {
        guard let id = d["id"] as? String, let name = d["name"] as? String else { return nil }
        let minutes = (d["minutes"] as? NSNumber)?.intValue ?? 30
        let price = (d["price"] as? NSNumber)?.doubleValue ?? 0
        return Service(id: id, name: name, minutes: minutes, price: price, active: d["active"] as? Bool ?? true,
                       icon: d["icon"] as? String ?? "pawprint.fill")
    }

    private static func vetDict(_ v: Vet) -> [String: Any] {
        return ["id": v.id, "name": v.name, "specialty": v.specialty, "shift": v.shift, "days": v.days, "active": v.active]
    }

    private static func vet(from d: [String: Any]) -> Vet? {
        guard let id = d["id"] as? String, let name = d["name"] as? String else { return nil }
        var days = [true, true, true, true, true, true, false]
        if let arr = d["days"] as? [Bool], arr.count == 7 { days = arr }
        return Vet(id: id, name: name, specialty: d["specialty"] as? String ?? "", shift: (d["shift"] as? NSNumber)?.intValue ?? 0,
                   days: days, active: d["active"] as? Bool ?? true)
    }

    private static func appointmentDict(_ a: Appointment) -> [String: Any] {
        return ["id": a.id, "ownerId": a.ownerId, "petId": a.petId, "serviceId": a.serviceId, "vetId": a.vetId,
                "date": a.date.timeIntervalSince1970, "status": a.status.rawValue]
    }

    private static func appointment(from d: [String: Any]) -> Appointment? {
        guard let id = d["id"] as? String, let owner = d["ownerId"] as? String, let petId = d["petId"] as? String,
              let serviceId = d["serviceId"] as? String, let vetId = d["vetId"] as? String,
              let seconds = (d["date"] as? NSNumber)?.doubleValue else { return nil }
        return Appointment(id: id, ownerId: owner, petId: petId, serviceId: serviceId, vetId: vetId,
                           date: Date(timeIntervalSince1970: seconds),
                           status: AppointmentStatus(rawValue: d["status"] as? String ?? "pending") ?? .pending)
    }

    private func notify() {
        NotificationCenter.default.post(name: DataStore.didChange, object: nil)
    }

    // MARK: - Sesión (Firebase Authentication)

    var currentUser: Account? {
        guard let id = currentUserId else { return nil }
        return account(id)
    }

    /// Inicia sesión. `completion` recibe un mensaje de error, o nil si todo salió bien.
    func signIn(email: String, password: String, completion: @escaping (String?) -> Void) {
        let mail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        Auth.auth().signIn(withEmail: mail, password: password) { result, error in
            let uid = result?.user.uid
            let failure: String? = error.map { friendlyAuthMessage($0) }
            Task { @MainActor in
                if let message = failure {
                    completion(message)
                    return
                }
                guard let uid = uid else {
                    completion("No se pudo iniciar sesión.")
                    return
                }
                DataStore.shared.bootstrap(uid: uid, email: mail, name: nil, phone: nil, completion: completion)
            }
        }
    }

    /// Crea una cuenta de cliente y deja la sesión iniciada.
    func register(name: String, email: String, phone: String, password: String, completion: @escaping (String?) -> Void) {
        let mail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        Auth.auth().createUser(withEmail: mail, password: password) { result, error in
            let uid = result?.user.uid
            let failure: String? = error.map { friendlyAuthMessage($0) }
            Task { @MainActor in
                if let message = failure {
                    completion(message)
                    return
                }
                guard let uid = uid else {
                    completion("No se pudo crear la cuenta.")
                    return
                }
                DataStore.shared.bootstrap(uid: uid, email: mail, name: cleanName, phone: phone, completion: completion)
            }
        }
    }

    func logout() {
        for l in listeners { l.remove() }
        listeners = []
        try? Auth.auth().signOut()
        currentUserId = nil
        accounts = []
        pets = []
        services = []
        vets = []
        appointments = []
        configLoaded = false
        servicesLoaded = false
        vetsLoaded = false
        catalogSeeded = true
    }

    /// Carga (o crea) el perfil del usuario en Firestore y empieza a escuchar los datos.
    private func bootstrap(uid: String, email: String, name: String?, phone: String?, completion: @escaping (String?) -> Void) {
        db.collection("users").document(uid).getDocument { snap, error in
            let data = snap?.data()
            let failed = error != nil
            Task { @MainActor in
                let store = DataStore.shared
                if failed && data == nil {
                    completion("No se pudo leer tu perfil. Revisa tu conexión e inténtalo de nuevo.")
                    return
                }
                var account: Account
                if let d = data, let existing = DataStore.account(from: d, id: uid) {
                    account = existing
                    // Si el correo cambió en Firebase Authentication, se sincroniza con el perfil.
                    if !email.isEmpty && account.email != email {
                        account.email = email
                        store.db.collection("users").document(uid).setData(["email": email], merge: true)
                    }
                } else {
                    let role: Role = DataStore.adminEmails.contains(email) ? .admin : .client
                    var display = name ?? ""
                    if display.isEmpty { display = String(email.split(separator: "@").first ?? "Usuario") }
                    account = Account(id: uid, name: display, email: email, phone: phone ?? "", password: "", role: role,
                                      address: "", remindersOn: true)
                    store.db.collection("users").document(uid).setData(DataStore.accountDict(account))
                }
                store.accounts = [account]
                store.currentUserId = uid
                store.startListeners(role: account.role, uid: uid)
                completion(nil)
            }
        }
    }

    // MARK: - Escucha en tiempo real

    private func startListeners(role: Role, uid: String) {
        for l in listeners { l.remove() }
        listeners = []

        if role == .admin {
            listeners.append(db.collection("users").addSnapshotListener { snap, _ in
                let raw: [(String, [String: Any])] = snap?.documents.map { ($0.documentID, $0.data()) } ?? []
                Task { @MainActor in
                    let store = DataStore.shared
                    var list: [Account] = []
                    for item in raw {
                        if let a = DataStore.account(from: item.1, id: item.0) { list.append(a) }
                    }
                    if !list.isEmpty { store.accounts = list }
                    store.notify()
                }
            })
        }

        listeners.append(db.collection("pets").addSnapshotListener { snap, _ in
            let raw: [[String: Any]] = snap?.documents.map { $0.data() } ?? []
            Task { @MainActor in
                let store = DataStore.shared
                var list: [Pet] = []
                for d in raw { if let p = DataStore.pet(from: d) { list.append(p) } }
                store.pets = list
                store.notify()
            }
        })

        listeners.append(db.collection("appointments").addSnapshotListener { snap, _ in
            let raw: [[String: Any]] = snap?.documents.map { $0.data() } ?? []
            Task { @MainActor in
                let store = DataStore.shared
                var list: [Appointment] = []
                for d in raw { if let a = DataStore.appointment(from: d) { list.append(a) } }
                store.appointments = list
                store.notify()
            }
        })

        // Los servicios se descargan con la API REST de Firestore (URLSession): ver FirestoreREST.swift
        refreshServices()

        listeners.append(db.collection("vets").addSnapshotListener { snap, _ in
            let raw: [[String: Any]] = snap?.documents.map { $0.data() } ?? []
            Task { @MainActor in
                let store = DataStore.shared
                var list: [Vet] = []
                for d in raw { if let v = DataStore.vet(from: d) { list.append(v) } }
                store.vets = list.sorted { $0.id < $1.id }
                store.vetsLoaded = true
                store.seedCatalogIfNeeded()
                store.notify()
            }
        })

        listeners.append(db.collection("config").document("clinic").addSnapshotListener { snap, _ in
            let data = snap?.data()
            Task { @MainActor in
                let store = DataStore.shared
                if let d = data {
                    store.clinicOpen = d["open"] as? Bool ?? true
                    store.catalogSeeded = d["seeded"] as? Bool ?? false
                } else {
                    store.catalogSeeded = false
                }
                store.configLoaded = true
                store.seedCatalogIfNeeded()
                store.notify()
            }
        })
    }

    /// La primera vez que se usa la base de datos, crea los servicios y veterinarios iniciales.
    private func seedCatalogIfNeeded() {
        if !(configLoaded && servicesLoaded && vetsLoaded) || catalogSeeded { return }
        catalogSeeded = true
        if services.isEmpty {
            let defaults = [
                Service(id: "s1", name: "Consulta general", minutes: 30, price: 50, active: true, icon: "heart"),
                Service(id: "s2", name: "Vacunación", minutes: 20, price: 65, active: true, icon: "syringe"),
                Service(id: "s3", name: "Baño & Grooming", minutes: 60, price: 75, active: true, icon: "drop"),
                Service(id: "s4", name: "Desparasitación", minutes: 20, price: 45, active: true, icon: "checkmark.shield")
            ]
            for s in defaults { db.collection("services").document(s.id).setData(DataStore.serviceDict(s)) }
            services = defaults
        }
        if vets.isEmpty {
            let defaults = [
                Vet(id: "v1", name: "Dr. Pedro Gómez", specialty: "Medicina general y cirugía", shift: 0,
                    days: [true, true, true, true, true, true, false], active: true),
                Vet(id: "v2", name: "Dra. María Silva", specialty: "Dermatología y grooming", shift: 1,
                    days: [true, true, true, true, true, false, false], active: true)
            ]
            for v in defaults { db.collection("vets").document(v.id).setData(DataStore.vetDict(v)) }
        }
        db.collection("config").document("clinic").setData(["seeded": true, "open": clinicOpen], merge: true)
    }

    // MARK: - Servicios por API REST

    /// Vuelve a descargar el catálogo de servicios con la API REST de Firestore (URLSession).
    /// Si la petición REST falla (sin internet, permisos...), se lee con el SDK de Firebase como respaldo.
    func refreshServices() {
        Task {
            do {
                let list = try await FirestoreREST.fetchServices()
                self.applyServices(list)
            } catch {
                print("[REST] Falló la consulta de servicios (\(error)). Se usa el SDK como respaldo.")
                self.loadServicesWithSDK()
            }
        }
    }

    private func applyServices(_ list: [Service]) {
        if currentUserId == nil { return }
        services = list.sorted { $0.id < $1.id }
        servicesLoaded = true
        seedCatalogIfNeeded()
        notify()
    }

    private func loadServicesWithSDK() {
        db.collection("services").getDocuments { snap, _ in
            let raw: [[String: Any]] = snap?.documents.map { $0.data() } ?? []
            Task { @MainActor in
                let store = DataStore.shared
                var list: [Service] = []
                for d in raw { if let s = DataStore.service(from: d) { list.append(s) } }
                store.applyServices(list)
            }
        }
    }

    /// Guarda el estado Abierto/Cerrado de la clínica.
    func save() {
        db.collection("config").document("clinic").setData(["open": clinicOpen], merge: true)
    }

    /// Borra las mascotas y citas de la cuenta actual (útil para volver a probar desde cero).
    func resetDemoData() {
        guard let uid = currentUserId else { return }
        for p in pets.filter({ $0.ownerId == uid }) { db.collection("pets").document(p.id).delete() }
        for a in appointments.filter({ $0.ownerId == uid }) { db.collection("appointments").document(a.id).delete() }
        pets.removeAll(where: { $0.ownerId == uid })
        appointments.removeAll(where: { $0.ownerId == uid })
    }

    func updateAccount(_ acc: Account) {
        if let i = accounts.firstIndex(where: { $0.id == acc.id }) { accounts[i] = acc }
        db.collection("users").document(acc.id).setData(DataStore.accountDict(acc))
    }

    // MARK: - Cambiar correo y contraseña (Firebase Authentication)

    /// Cambia la contraseña. Primero vuelve a validar la contraseña actual.
    func changePassword(current: String, new: String, completion: @escaping (String?) -> Void) {
        guard let user = Auth.auth().currentUser, let mail = user.email else {
            completion("No hay una sesión activa.")
            return
        }
        let credential = EmailAuthProvider.credential(withEmail: mail, password: current)
        user.reauthenticate(with: credential) { _, error in
            if let error = error {
                let message = reauthMessage(error)
                Task { @MainActor in completion(message) }
                return
            }
            Auth.auth().currentUser?.updatePassword(to: new) { error in
                let failure: String? = error.map { friendlyAuthMessage($0) }
                Task { @MainActor in completion(failure) }
            }
        }
    }

    /// Pide cambiar el correo: Firebase envía un enlace de confirmación al correo NUEVO
    /// y el cambio se aplica cuando la persona lo abre.
    func changeEmail(newEmail: String, currentPassword: String, completion: @escaping (String?) -> Void) {
        let newMail = newEmail.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard let user = Auth.auth().currentUser, let mail = user.email else {
            completion("No hay una sesión activa.")
            return
        }
        let credential = EmailAuthProvider.credential(withEmail: mail, password: currentPassword)
        user.reauthenticate(with: credential) { _, error in
            if let error = error {
                let message = reauthMessage(error)
                Task { @MainActor in completion(message) }
                return
            }
            Auth.auth().currentUser?.sendEmailVerification(beforeUpdatingEmail: newMail) { error in
                let failure: String? = error.map { friendlyAuthMessage($0) }
                Task { @MainActor in completion(failure) }
            }
        }
    }

    // MARK: - Consultas

    func account(_ id: String) -> Account? {
        return accounts.first(where: { $0.id == id })
    }

    func pet(_ id: String) -> Pet? {
        return pets.first(where: { $0.id == id })
    }

    func service(_ id: String) -> Service? {
        return services.first(where: { $0.id == id })
    }

    func vet(_ id: String) -> Vet? {
        return vets.first(where: { $0.id == id })
    }

    func petsOf(_ ownerId: String) -> [Pet] {
        return pets.filter { $0.ownerId == ownerId }
    }

    func appointmentsOf(_ ownerId: String) -> [Appointment] {
        return ordered(appointments.filter { $0.ownerId == ownerId })
    }

    func appointmentsFor(pet petId: String) -> [Appointment] {
        return ordered(appointments.filter { $0.petId == petId })
    }

    /// Primero las citas vigentes (más próxima arriba), luego el historial (más reciente arriba).
    func ordered(_ list: [Appointment]) -> [Appointment] {
        let active = list.filter { $0.status.isActive }.sorted { $0.date < $1.date }
        let rest = list.filter { !$0.status.isActive }.sorted { $0.date > $1.date }
        return active + rest
    }

    func nextAppointment(of ownerId: String) -> Appointment? {
        let start = Calendar.current.startOfDay(for: Date())
        let list = appointments.filter { $0.ownerId == ownerId && $0.status.isActive && $0.date >= start }
        return list.sorted { $0.date < $1.date }.first
    }

    func appointmentsToday() -> [Appointment] {
        let cal = Calendar.current
        return appointments.filter { cal.isDateInToday($0.date) }
    }

    func count(_ status: AppointmentStatus) -> Int {
        return appointments.filter { $0.status == status }.count
    }

    // MARK: - Citas

    private func weekdayIndex(_ d: Date) -> Int {
        let w = Calendar.current.component(.weekday, from: d)   // 1 = domingo
        return (w + 5) % 7                                       // 0 = lunes ... 6 = domingo
    }

    private func minutesOfDay(_ d: Date) -> Int {
        let c = Calendar.current.dateComponents([.hour, .minute], from: d)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }

    func vetWorks(_ v: Vet, at d: Date) -> Bool {
        if !v.active { return false }
        let wd = weekdayIndex(d)
        if wd < 0 || wd >= v.days.count || !v.days[wd] { return false }
        let m = minutesOfDay(d)
        switch v.shift {
        case 0: return m >= 480 && m < 840
        case 1: return m >= 840 && m < 1200
        default: return m >= 480 && m < 1200
        }
    }

    private func isVetFree(_ v: Vet, at d: Date) -> Bool {
        for a in appointments {
            if a.vetId == v.id && a.status.isActive && abs(a.date.timeIntervalSince(d)) < 60 { return false }
        }
        return true
    }

    /// Veterinarios que trabajan y están libres en esa fecha y hora.
    func availableVets(at d: Date) -> [Vet] {
        return vets.filter { vetWorks($0, at: d) && isVetFree($0, at: d) }
    }

    func availableVet(serviceId: String, at d: Date) -> Vet? {
        let free = vets.filter { vetWorks($0, at: d) && isVetFree($0, at: d) }
        if free.isEmpty { return nil }
        let name = (service(serviceId)?.name ?? "").lowercased()
        let wantsGrooming = name.contains("baño") || name.contains("groom")
        var preferred: [Vet] = []
        for v in free {
            let sp = v.specialty.lowercased()
            if wantsGrooming {
                if sp.contains("groom") || sp.contains("derma") { preferred.append(v) }
            } else {
                if sp.contains("general") || sp.contains("cirug") { preferred.append(v) }
            }
        }
        return preferred.first ?? free.first
    }

    func isSlotAvailable(serviceId: String, at d: Date) -> Bool {
        if d <= Date() { return false }
        return availableVet(serviceId: serviceId, at: d) != nil
    }

    /// Si `vetId` es nil se asigna un veterinario automáticamente; si no, se usa el que eligió el cliente.
    func createAppointment(ownerId: String, petId: String, serviceId: String, date: Date, vetId: String? = nil) -> Appointment? {
        var chosen: Vet? = nil
        if let id = vetId {
            chosen = availableVets(at: date).first(where: { $0.id == id })
        } else {
            chosen = availableVet(serviceId: serviceId, at: date)
        }
        guard let vet = chosen else { return nil }
        let a = Appointment(id: UUID().uuidString, ownerId: ownerId, petId: petId, serviceId: serviceId,
                            vetId: vet.id, date: date, status: .pending)
        appointments.append(a)
        db.collection("appointments").document(a.id).setData(DataStore.appointmentDict(a))
        return a
    }

    func setStatus(_ id: String, _ status: AppointmentStatus) {
        guard let i = appointments.firstIndex(where: { $0.id == id }) else { return }
        appointments[i].status = status
        db.collection("appointments").document(id).setData(["status": status.rawValue], merge: true)
        if status == .attended {
            let a = appointments[i]
            let serviceName = (service(a.serviceId)?.name ?? "").lowercased()
            if serviceName.contains("vacun"), let pi = pets.firstIndex(where: { $0.id == a.petId }) {
                pets[pi].health = .healthy
                db.collection("pets").document(a.petId).setData(["health": PetHealth.healthy.rawValue], merge: true)
            }
        }
    }

    // MARK: - Mascotas

    func addPet(_ p: Pet) {
        pets.append(p)
        db.collection("pets").document(p.id).setData(DataStore.petDict(p))
    }

    func updatePet(_ p: Pet) {
        if let i = pets.firstIndex(where: { $0.id == p.id }) { pets[i] = p }
        db.collection("pets").document(p.id).setData(DataStore.petDict(p))
    }

    func deletePet(_ id: String) {
        for a in appointments where a.petId == id {
            db.collection("appointments").document(a.id).delete()
        }
        db.collection("pets").document(id).delete()
        pets.removeAll(where: { $0.id == id })
        appointments.removeAll(where: { $0.petId == id })
    }

    // MARK: - Servicios y veterinarios

    func addService(_ s: Service) {
        services.append(s)
        db.collection("services").document(s.id).setData(DataStore.serviceDict(s)) { _ in
            Task { @MainActor in DataStore.shared.refreshServices() }
        }
    }

    func updateService(_ s: Service) {
        if let i = services.firstIndex(where: { $0.id == s.id }) { services[i] = s }
        db.collection("services").document(s.id).setData(DataStore.serviceDict(s)) { _ in
            Task { @MainActor in DataStore.shared.refreshServices() }
        }
    }

    func deleteService(_ id: String) {
        services.removeAll(where: { $0.id == id })
        db.collection("services").document(id).delete { _ in
            Task { @MainActor in DataStore.shared.refreshServices() }
        }
    }

    func setVets(_ list: [Vet]) {
        let newIds = list.map { $0.id }
        for old in vets where !newIds.contains(old.id) {
            db.collection("vets").document(old.id).delete()
        }
        vets = list
        for v in list { db.collection("vets").document(v.id).setData(DataStore.vetDict(v)) }
    }
}
