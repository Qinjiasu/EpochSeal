import Foundation
import UIKit

/// 胶囊附图的本地存放：写进 Application Support/Images，文件名就是胶囊 ID。
///
/// 图片永远不出这台设备，也没有任何上传路径。
enum ImageStore {
    static let folderName = "Images"

    static var folderURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let dir = base.appendingPathComponent(folderName, isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static func url(for name: String) -> URL {
        folderURL.appendingPathComponent(name)
    }

    /// 把原图压到长边 1280、JPEG 0.72，再落到沙盒里。
    static func save(_ data: Data, id: UUID) throws -> String {
        guard let compressed = compress(data) else {
            throw NSError(domain: "EpochSeal.Image", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: "这张图片读不出来"])
        }
        let name = "\(id.uuidString).jpg"
        try compressed.write(to: url(for: name), options: .atomic)
        return name
    }

    static func load(_ name: String?) -> UIImage? {
        guard let name, !name.isEmpty else { return nil }
        return UIImage(contentsOfFile: url(for: name).path)
    }

    static func delete(_ name: String?) {
        guard let name, !name.isEmpty else { return }
        try? FileManager.default.removeItem(at: url(for: name))
    }

    static func compress(_ data: Data, maxSide: CGFloat = 1280, quality: CGFloat = 0.72) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let size = image.size
        guard size.width > 0, size.height > 0 else { return nil }
        let scale = min(1, maxSide / max(size.width, size.height))
        if scale >= 1, let plain = image.jpegData(compressionQuality: quality) {
            return plain
        }
        let target = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        let renderer = UIGraphicsImageRenderer(size: target)
        let resized = renderer.image { _ in
            UIColor.white.setFill()
            UIBezierPath(rect: CGRect(origin: .zero, size: target)).fill()
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        return resized.jpegData(compressionQuality: quality)
    }
}
