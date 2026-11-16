import Foundation
import UIKit
import SwiftUI

@Observable
final class ProfileImageManager: @unchecked Sendable {
    static let shared = ProfileImageManager()
    
    var avatarImage: UIImage?
    
    private let fileName = "user_profile_avatar.jpg"
    
    private var avatarURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent(fileName)
    }
    
    private init() {
        loadAvatar()
    }
    
    func loadAvatar() {
        // 1. Try persistent file in Documents directory
        if FileManager.default.fileExists(atPath: avatarURL.path),
           let data = try? Data(contentsOf: avatarURL),
           let image = UIImage(data: data) {
            self.avatarImage = image
            return
        }
        
        // 2. Migration: Check legacy UserDefaults blob if present
        if let legacyData = UserDefaults.standard.data(forKey: "profileImageData"), !legacyData.isEmpty,
           let legacyImage = UIImage(data: legacyData) {
            saveAvatar(legacyImage)
            UserDefaults.standard.removeObject(forKey: "profileImageData")
            return
        }
        
        self.avatarImage = nil
    }
    
    func saveAvatar(_ image: UIImage) {
        let targetDimension: CGFloat = 400
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: targetDimension, height: targetDimension), format: format)
        let normalizedImage = renderer.image { _ in
            let aspectScale = max(targetDimension / image.size.width, targetDimension / image.size.height)
            let drawW = image.size.width * aspectScale
            let drawH = image.size.height * aspectScale
            let drawX = (targetDimension - drawW) / 2
            let drawY = (targetDimension - drawH) / 2
            image.draw(in: CGRect(x: drawX, y: drawY, width: drawW, height: drawH))
        }
        
        guard let jpegData = normalizedImage.jpegData(compressionQuality: 0.85) else { return }
        
        do {
            try jpegData.write(to: avatarURL, options: .atomic)
            DispatchQueue.main.async {
                self.avatarImage = normalizedImage
            }
        } catch {
            print("[ProfileImageManager] Failed to write avatar to disk: \(error)")
        }
    }
    
    func clearAvatar() {
        try? FileManager.default.removeItem(at: avatarURL)
        DispatchQueue.main.async {
            self.avatarImage = nil
        }
    }
}
