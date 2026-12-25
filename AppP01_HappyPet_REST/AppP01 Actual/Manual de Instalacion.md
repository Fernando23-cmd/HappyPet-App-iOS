# HappyPet – AppP01 (versión con funcionalidades)

## Cómo abrirlo
1. Descomprime el zip y abre `AppP01 Actual/AppP01/AppP01.xcodeproj` en Xcode.
2. Elige un simulador iPhone (por ejemplo iPhone 17 Pro) y presiona Run (▶).
   Los archivos .swift nuevos se incluyen solos (el proyecto usa carpetas sincronizadas).

## Cuentas de prueba
| Rol | Correo | Contraseña |
|---|---|---|
| Cliente | camila.mendoza@email.com | 123456 |
| Administrador | admin@happypet.com | admin123 |

También puedes crear un cliente nuevo desde "Regístrate".
Los datos se guardan en el dispositivo; en Perfil > Ayuda y soporte > "Restablecer datos de prueba" vuelve todo al inicio.

## Qué hace cada panel
**Cliente**
- Login: valida campos, ojo para ver la contraseña, según el rol abre el panel de cliente o de administrador.
- Crear cuenta: valida nombre, correo, teléfono y contraseña; no permite correos repetidos.
- Panel usuario: próxima cita real, accesos rápidos (solicitar cita, mascotas, vacunas, clínica), mascotas y recordatorio de vacuna.
- Solicitar cita: elegir mascota, servicio, fecha (5 días) y hora; los horarios ocupados o sin veterinario se deshabilitan; asigna veterinario automáticamente.
- Mis citas: filtros Todas/Pendientes/Confirmadas/Atendidas, detalle y cancelar cita, botón + para solicitar.
- Mis mascotas: agregar, editar, eliminar y pedir cita para una mascota.
- Mi perfil: editar datos, dirección, recordatorios, ayuda y cerrar sesión.

**Administrador**
- Panel admin: indicadores en vivo, estado Abierto/Cerrado (tócalo), aceptar/rechazar/atender citas.
- Gestión de citas: filtros y acciones Confirmar, Rechazar, Marcar atendida, Cancelar.
- Pacientes: buscador por mascota o dueño, historial y cambio de estado de salud.
- Servicios: crear, editar, activar/desactivar y eliminar (lo que activas aparece al cliente).
- Veterinarios: nuevo veterinario, activar/desactivar, turno, días de atención y "Guardar disponibilidad".
- Barra inferior y menú (☰) para moverse entre paneles y cerrar sesión.

Todo está conectado: si el cliente solicita una cita, aparece pendiente en el panel del administrador; al confirmarla, el cliente la ve confirmada.

## Para conectar Firebase después
Toda la lectura/escritura de datos está en `DataStore.swift`. Las pantallas no tocan la base de datos directamente.

---

## Consumo de APIs REST con URLSession (requisito del curso)

La app consume **dos APIs REST** con `URLSession` y `async/await`. Las peticiones se ven en la consola de Xcode con el prefijo `[REST]`.

### 1) API REST de Cloud Firestore (Google) — `FirestoreREST.swift`
- Petición: `GET https://firestore.googleapis.com/v1/projects/{PROJECT_ID}/databases/(default)/documents/services`
- Qué hace: descarga el **catálogo de servicios** (nombre, duración, precio, ícono, estado), convierte el JSON a objetos `Service` y los muestra a cliente y administrador.
- Autenticación: envía el token de la sesión iniciada (`Authorization: Bearer ...`) y la API key de `GoogleService-Info.plist`.
- Cuándo se llama: al iniciar sesión, al entrar a *Solicitar cita* y a *Servicios*, y después de crear/editar/eliminar un servicio.
- Respaldo: si la petición REST falla (sin internet o permisos), se lee con el SDK de Firebase para que la app no se quede sin servicios.
- Código clave: `fetchServices()` (la petición) y `parseServices(_:)` (JSON -> modelo).

### 2) Dog CEO API (pública, sin clave) — `DogAPI.swift`
- `GET https://dog.ceo/api/breeds/list/all` -> lista de razas. Se usa en el botón **"Ver razas"** del formulario de mascotas (`BreedPickerViewController.swift`, con buscador).
- `GET https://dog.ceo/api/breed/{raza}/images/random` -> foto de la raza. Si el perro no tiene foto propia, se muestra una foto de su raza (cliente y administrador).
- Prioridad de la imagen de una mascota: 1) foto subida por el cliente, 2) foto de la raza desde la API, 3) avatar por defecto.

### Archivos nuevos / modificados
- Nuevos: `FirestoreREST.swift`, `DogAPI.swift`, `BreedPickerViewController.swift`
- Modificados (cambios pequeños): `DataStore.swift` (servicios por REST), `FormViewController.swift` (campo "raza"), `MisMascotasViewController.swift`, `ImageTools.swift` (foto de la raza), `ServiciosViewController.swift`, `SolicitarCitaViewController.swift`.

### Para explicar en la exposición
1. Se arma la URL y un `URLRequest` (método GET, encabezados).
2. `URLSession.shared.data(for:)` hace la petición HTTPS (con `await`).
3. Se revisa el código de estado HTTP (200-299).
4. `JSONSerialization` convierte el JSON en diccionarios y se construyen los modelos (`Service`, `Breed`).
5. La pantalla se actualiza con los datos recibidos.
