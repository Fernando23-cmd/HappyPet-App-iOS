//
//  BreedPickerViewController.swift
//  AppP01
//
//  Lista de razas de perro con buscador. Los datos vienen de la Dog CEO API (REST, URLSession).
//

import UIKit

final class BreedPickerViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    private let onSelect: (String) -> Void
    private var all: [DogAPI.Breed] = []
    private var filtered: [DogAPI.Breed] = []

    private let searchField = UITextField()
    private let statusLabel = UILabel()
    private let table = UITableView()

    init(onSelect: @escaping (String) -> Void) {
        self.onSelect = onSelect
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .pageSheet
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) no se usa en esta pantalla")
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return .portrait
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.cream

        let titleLabel = UI.label("Razas de perro", size: 22, bold: true, color: Theme.brown)
        let subtitle = UI.label("Lista obtenida de la API REST dog.ceo", size: 12, color: Theme.muted)
        view.addSubview(titleLabel)
        view.addSubview(subtitle)

        searchField.translatesAutoresizingMaskIntoConstraints = false
        searchField.backgroundColor = UIColor.white
        searchField.layer.cornerRadius = 16
        searchField.layer.borderWidth = 1.5
        searchField.layer.borderColor = Theme.line.cgColor
        searchField.font = UIFont.systemFont(ofSize: 16)
        searchField.placeholder = "Buscar raza…"
        searchField.autocorrectionType = .no
        searchField.autocapitalizationType = .none
        searchField.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 44))
        searchField.leftViewMode = .always
        searchField.addAction(UIAction { [weak self] _ in self?.applyFilter() }, for: .editingChanged)
        view.addSubview(searchField)

        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        statusLabel.font = UIFont.systemFont(ofSize: 14)
        statusLabel.textColor = Theme.mid
        statusLabel.textAlignment = .center
        statusLabel.numberOfLines = 0
        view.addSubview(statusLabel)

        table.translatesAutoresizingMaskIntoConstraints = false
        table.backgroundColor = UIColor.clear
        table.dataSource = self
        table.delegate = self
        table.keyboardDismissMode = .onDrag
        table.register(UITableViewCell.self, forCellReuseIdentifier: "breedCell")
        view.addSubview(table)

        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 26),
            titleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            titleLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            subtitle.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2),
            subtitle.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            searchField.topAnchor.constraint(equalTo: subtitle.bottomAnchor, constant: 14),
            searchField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            searchField.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            searchField.heightAnchor.constraint(equalToConstant: 44),
            statusLabel.topAnchor.constraint(equalTo: searchField.bottomAnchor, constant: 24),
            statusLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            statusLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            table.topAnchor.constraint(equalTo: searchField.bottomAnchor, constant: 8),
            table.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            table.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            table.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        loadBreeds()
    }

    // MARK: - Datos (API REST)

    private func loadBreeds() {
        statusLabel.text = "Cargando razas…"
        statusLabel.isHidden = false
        Task {
            do {
                let list = try await DogAPI.shared.loadBreeds()
                all = list
                filtered = list
                statusLabel.isHidden = true
                table.reloadData()
            } catch {
                statusLabel.text = "No se pudo cargar la lista de razas. Revisa tu conexión a internet; también puedes escribir la raza a mano."
                statusLabel.isHidden = false
            }
        }
    }

    private func applyFilter() {
        let query = (searchField.text ?? "").lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        if query.isEmpty {
            filtered = all
        } else {
            filtered = all.filter { $0.name.lowercased().contains(query) }
        }
        table.reloadData()
    }

    // MARK: - Tabla

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return filtered.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "breedCell", for: indexPath)
        var content = cell.defaultContentConfiguration()
        content.text = filtered[indexPath.row].name
        cell.contentConfiguration = content
        cell.backgroundColor = UIColor.clear
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let name = filtered[indexPath.row].name
        let handler = onSelect
        dismiss(animated: true) { handler(name) }
    }
}
