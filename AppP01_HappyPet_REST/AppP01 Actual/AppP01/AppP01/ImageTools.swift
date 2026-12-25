//
//  ImageTools.swift
//  AppP01
//
//  Fotos: elegir de la galería, reducir de tamaño y guardar como texto (base64) en Firestore.
//  No necesita Firebase Storage ni permisos extra en Info.plist.
//

import UIKit
import PhotosUI

// MARK: - Caché de imágenes

enum PhotoCache {
    private static let cache = NSCache<NSString, UIImage>()

    /// Convierte el texto base64 guardado en Firestore en una imagen (con caché).
    static func image(from base64: String) -> UIImage? {
        if base64.isEmpty { return nil }
        let key = "\(base64.count)-\(base64.hashValue)" as NSString
        if let hit = cache.object(forKey: key) { return hit }
        guard let data = Data(base64Encoded: base64), let img = UIImage(data: data) else { return nil }
        cache.setObject(img, forKey: key)
        return img
    }
}

// MARK: - Reducir y codificar

extension UIImage {
    /// Reduce la imagen para que su lado más largo no pase de `maxSide` puntos.
    nonisolated func resized(maxSide: CGFloat) -> UIImage {
        let longest = max(self.size.width, self.size.height)
        if longest <= maxSide { return self }
        let ratio = maxSide / longest
        let newSize = CGSize(width: self.size.width * ratio, height: self.size.height * ratio)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: newSize, format: format)
        return renderer.image { _ in
            self.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }

    /// JPEG pequeño en base64 (unos 30–80 KB), seguro para guardar dentro de un documento de Firestore.
    nonisolated func base64JPEG(maxSide: CGFloat = 500, quality: CGFloat = 0.6) -> String? {
        return self.resized(maxSide: maxSide).jpegData(compressionQuality: quality)?.base64EncodedString()
    }
}

// MARK: - Foto del modelo

extension Pet {
    /// Foto subida por el cliente; si no hay, la foto de su raza desde la Dog CEO API (REST); si no, el avatar por defecto.
    var image: UIImage? {
        if let own = PhotoCache.image(from: photoBase64) { return own }
        if !isCat, let breedPhoto = DogAPI.shared.cachedPhoto(forBreed: breed) { return breedPhoto }
        return UIImage(named: imageName)
    }
}

extension Account {
    /// Foto de perfil, o nil si no ha subido ninguna.
    var photo: UIImage? {
        return PhotoCache.image(from: photoBase64)
    }
}

// MARK: - Selector de galería

final class PhotoPicker: NSObject, PHPickerViewControllerDelegate {

    private static var active: PhotoPicker?
    private let completion: (String) -> Void

    private init(completion: @escaping (String) -> Void) {
        self.completion = completion
    }

    /// Abre la galería. `completion` recibe la foto ya reducida y codificada en base64.
    static func present(from controller: UIViewController, completion: @escaping (String) -> Void) {
        var config = PHPickerConfiguration(photoLibrary: PHPhotoLibrary.shared())
        config.filter = .images
        config.selectionLimit = 1
        let picker = PHPickerViewController(configuration: config)
        let coordinator = PhotoPicker(completion: completion)
        picker.delegate = coordinator
        active = coordinator
        controller.present(picker, animated: true, completion: nil)
    }

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true, completion: nil)
        let done = completion
        PhotoPicker.active = nil
        guard let provider = results.first?.itemProvider, provider.canLoadObject(ofClass: UIImage.self) else { return }
        provider.loadObject(ofClass: UIImage.self) { object, _ in
            let encoded: String? = (object as? UIImage)?.base64JPEG()
            Task { @MainActor in
                if let text = encoded { done(text) }
            }
        }
    }
}
//  ImageTools.swift
//  AppP01
//
//  Created by XCODE on 12/12/26.
//

