//
//  FormViewController.swift
//  AppP01
//
//  Formulario reutilizable (hoja modal) para agregar o editar mascotas, servicios,
//  veterinarios y datos del perfil. Admite texto, números, teléfono, correo,
//  contraseña, opciones y foto.
//

import UIKit

struct FormField {
    enum Kind {
        case text
        case number
        case phone
        case email
        case secure
        case photo
        case breed
        case choice([String])
    }

    let key: String
    let title: String
    let placeholder: String
    let value: String
    let kind: Kind

    init(key: String, title: String, placeholder: String = "", value: String = "", kind: Kind = .text) {
        self.key = key
        self.title = title
        self.placeholder = placeholder
        self.value = value
        self.kind = kind
    }
}

final class FormViewController: UIViewController, UITextFieldDelegate {

    private let formTitle: String
    private let fields: [FormField]
    private let saveTitle: String
    private let onSave: (([String: String]) -> String?)?
    private let onSaveAsync: (([String: String], @escaping (String?) -> Void) -> Void)?
    private let onSuccess: (() -> Void)?

    private var inputs: [String: UITextField] = [:]
    private var segments: [String: UISegmentedControl] = [:]
    private var segmentOptions: [String: [String]] = [:]
    private var photos: [String: String] = [:]
    private var photoPreviews: [String: UIImageView] = [:]
    private var order: [UITextField] = []
    private let errorLabel = UILabel()
    private var saveButton: UIButton?
    private var isSaving = false

    private init(title: String, fields: [FormField], saveTitle: String,
                 onSave: (([String: String]) -> String?)?,
                 onSaveAsync: (([String: String], @escaping (String?) -> Void) -> Void)?,
                 onSuccess: (() -> Void)?) {
        self.formTitle = title
        self.fields = fields
        self.saveTitle = saveTitle
        self.onSave = onSave
        self.onSaveAsync = onSaveAsync
        self.onSuccess = onSuccess
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .pageSheet
    }

    /// Formulario normal: `onSave` devuelve un mensaje de error, o nil si todo salió bien.
    convenience init(title: String, fields: [FormField], saveTitle: String = "Guardar", onSave: @escaping ([String: String]) -> String?) {
        self.init(title: title, fields: fields, saveTitle: saveTitle, onSave: onSave, onSaveAsync: nil, onSuccess: nil)
    }

    /// Formulario con guardado que tarda (Firebase). Llama a `done(mensajeDeError)` o `done(nil)` al terminar.
    /// `onSuccess` se ejecuta cuando el formulario ya se cerró.
    convenience init(title: String, fields: [FormField], saveTitle: String = "Guardar",
                     onSaveAsync: @escaping ([String: String], @escaping (String?) -> Void) -> Void,
                     onSuccess: (() -> Void)? = nil) {
        self.init(title: title, fields: fields, saveTitle: saveTitle, onSave: nil, onSaveAsync: onSaveAsync, onSuccess: onSuccess)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) no se usa en este formulario")
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return .portrait
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.cream

        let titleLabel = UI.label(formTitle, size: 22, bold: true, color: Theme.brown)
        view.addSubview(titleLabel)

        let scroll = UIScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.keyboardDismissMode = .interactive
        scroll.alwaysBounceVertical = true
        view.addSubview(scroll)

        let stack = UIStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 6
        scroll.addSubview(stack)

        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 26),
            titleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            titleLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            scroll.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 12),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),
            stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 4),
            stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -24),
            stack.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor, constant: -24),
            stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -48)
        ])

        for field in fields {
            let caption = UI.label(field.title, size: 13, bold: true, color: Theme.mid)
            stack.addArrangedSubview(caption)

            switch field.kind {
            case .choice(let options):
                let seg = UISegmentedControl(items: options)
                seg.translatesAutoresizingMaskIntoConstraints = false
                seg.heightAnchor.constraint(equalToConstant: 40).isActive = true
                seg.selectedSegmentTintColor = Theme.primary
                seg.setTitleTextAttributes([NSAttributedString.Key.foregroundColor: UIColor.white], for: .selected)
                seg.setTitleTextAttributes([NSAttributedString.Key.foregroundColor: Theme.mid], for: .normal)
                var index = 0
                if let found = options.firstIndex(of: field.value) { index = found }
                seg.selectedSegmentIndex = index
                segments[field.key] = seg
                segmentOptions[field.key] = options
                stack.addArrangedSubview(seg)
            case .photo:
                stack.addArrangedSubview(makePhotoRow(field))
            case .breed:
                let tf = makeTextField(field)
                inputs[field.key] = tf
                order.append(tf)
                attachBreedButton(to: tf)
                stack.addArrangedSubview(tf)
            default:
                let tf = makeTextField(field)
                inputs[field.key] = tf
                order.append(tf)
                stack.addArrangedSubview(tf)
            }
            stack.setCustomSpacing(16, after: stack.arrangedSubviews[stack.arrangedSubviews.count - 1])
        }

        errorLabel.translatesAutoresizingMaskIntoConstraints = false
        errorLabel.font = UIFont.boldSystemFont(ofSize: 13)
        errorLabel.textColor = Theme.badFg
        errorLabel.numberOfLines = 0
        errorLabel.isHidden = true
        stack.addArrangedSubview(errorLabel)

        let save = UI.button(saveTitle, bg: Theme.primary, fg: UIColor.white, height: 52, size: 16)
        save.addAction(UIAction { [weak self] _ in self?.save() }, for: .touchUpInside)
        stack.addArrangedSubview(save)
        saveButton = save

        let cancel = UI.button("Cancelar", bg: Theme.grayBg, fg: Theme.mid, height: 46, size: 15)
        cancel.addAction(UIAction { [weak self] _ in self?.dismiss(animated: true, completion: nil) }, for: .touchUpInside)
        stack.addArrangedSubview(cancel)
    }

    // MARK: - Foto

    private func makePhotoRow(_ field: FormField) -> UIView {
        let key = field.key
        photos[key] = field.value

        let preview = UIImageView()
        preview.translatesAutoresizingMaskIntoConstraints = false
        preview.clipsToBounds = true
        preview.layer.cornerRadius = 45
        preview.backgroundColor = Theme.peachLight
        preview.tintColor = Theme.peach
        preview.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 30)
        preview.widthAnchor.constraint(equalToConstant: 90).isActive = true
        preview.heightAnchor.constraint(equalToConstant: 90).isActive = true
        photoPreviews[key] = preview
        paintPhoto(key: key)

        let pick = UI.button("Elegir foto", bg: Theme.peachLight, fg: Theme.brown, height: 40, size: 14)
        pick.addAction(UIAction { [weak self] _ in self?.pickPhoto(key: key) }, for: .touchUpInside)
        let remove = UI.button("Quitar foto", bg: Theme.grayBg, fg: Theme.badFg, height: 34, size: 13)
        remove.addAction(UIAction { [weak self] _ in
            self?.photos[key] = ""
            self?.paintPhoto(key: key)
        }, for: .touchUpInside)

        let buttons = UI.vstack([pick, remove], spacing: 8)
        return UI.hstack([preview, buttons], spacing: 16)
    }

    private func pickPhoto(key: String) {
        view.endEditing(true)
        PhotoPicker.present(from: self) { [weak self] base64 in
            self?.photos[key] = base64
            self?.paintPhoto(key: key)
        }
    }

    private func paintPhoto(key: String) {
        guard let preview = photoPreviews[key] else { return }
        if let img = PhotoCache.image(from: photos[key] ?? "") {
            preview.image = img
            preview.contentMode = .scaleAspectFill
        } else {
            preview.image = UIImage(systemName: "camera.fill")
            preview.contentMode = .center
        }
    }

    // MARK: - Raza (lista de la Dog CEO API)

    private func attachBreedButton(to tf: UITextField) {
        let button = UIButton(type: .system)
        button.setTitle("Ver razas", for: .normal)
        button.setTitleColor(Theme.primary, for: .normal)
        button.titleLabel?.font = UIFont.boldSystemFont(ofSize: 13)
        button.frame = CGRect(x: 0, y: 0, width: 92, height: 48)
        button.addAction(UIAction { [weak self, weak tf] _ in
            guard let self = self, let tf = tf else { return }
            self.openBreedPicker(for: tf)
        }, for: .touchUpInside)
        tf.rightView = button
        tf.rightViewMode = .always
    }

    private func openBreedPicker(for tf: UITextField) {
        view.endEditing(true)
        var species = ""
        if let seg = segments["species"], let options = segmentOptions["species"] {
            let i = seg.selectedSegmentIndex
            if i >= 0 && i < options.count { species = options[i] }
        }
        if species == "Gato" {
            let alert = UIAlertController(title: "Razas de perro",
                                          message: "La lista viene de una API de perros. Para un gato escribe la raza a mano.",
                                          preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Entendido", style: .default, handler: nil))
            present(alert, animated: true, completion: nil)
            return
        }
        let picker = BreedPickerViewController { name in tf.text = name }
        present(picker, animated: true, completion: nil)
    }

    // MARK: - Campos de texto

    private func makeTextField(_ field: FormField) -> UITextField {
        let tf = UITextField()
        tf.translatesAutoresizingMaskIntoConstraints = false
        tf.backgroundColor = UIColor.white
        tf.layer.cornerRadius = 16
        tf.layer.borderWidth = 1.5
        tf.layer.borderColor = Theme.line.cgColor
        tf.font = UIFont.systemFont(ofSize: 16)
        tf.textColor = Theme.dark
        tf.placeholder = field.placeholder
        tf.text = field.value
        tf.autocorrectionType = .no
        tf.delegate = self
        tf.returnKeyType = .next
        tf.heightAnchor.constraint(equalToConstant: 48).isActive = true
        let pad = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 48))
        tf.leftView = pad
        tf.leftViewMode = .always
        switch field.kind {
        case .number:
            tf.keyboardType = .decimalPad
        case .phone:
            tf.keyboardType = .phonePad
        case .email:
            tf.keyboardType = .emailAddress
            tf.autocapitalizationType = .none
        case .secure:
            tf.isSecureTextEntry = true
            tf.autocapitalizationType = .none
        default:
            tf.keyboardType = .default
        }
        return tf
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if let i = order.firstIndex(of: textField), i + 1 < order.count {
            order[i + 1].becomeFirstResponder()
        } else {
            textField.resignFirstResponder()
        }
        return true
    }

    // MARK: - Guardar

    private func showError(_ message: String) {
        errorLabel.text = message
        errorLabel.isHidden = false
    }

    private func save() {
        if isSaving { return }
        view.endEditing(true)
        var values: [String: String] = [:]
        for field in fields {
            if let tf = inputs[field.key] {
                let raw = tf.text ?? ""
                if case .secure = field.kind {
                    values[field.key] = raw          // las contraseñas no se recortan
                } else {
                    values[field.key] = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                }
            } else if let seg = segments[field.key], let options = segmentOptions[field.key] {
                let i = seg.selectedSegmentIndex
                values[field.key] = (i >= 0 && i < options.count) ? options[i] : ""
            } else if let photo = photos[field.key] {
                values[field.key] = photo
            }
        }

        if let syncSave = onSave {
            if let message = syncSave(values) {
                showError(message)
            } else {
                dismiss(animated: true, completion: nil)
            }
        } else if let asyncSave = onSaveAsync {
            isSaving = true
            errorLabel.isHidden = true
            saveButton?.isEnabled = false
            saveButton?.setTitle("Guardando…", for: .normal)
            asyncSave(values) { [weak self] message in
                guard let self = self else { return }
                self.isSaving = false
                self.saveButton?.isEnabled = true
                self.saveButton?.setTitle(self.saveTitle, for: .normal)
                if let message = message {
                    self.showError(message)
                } else {
                    let finished = self.onSuccess
                    self.dismiss(animated: true) { finished?() }
                }
            }
        }
    }
}
