import SwiftUI
import UIKit

/// 内存图片缓存，避免列表快速滑动时重复下载与内存暴涨
@MainActor
final class ImageMemoryCache {
    static let shared = ImageMemoryCache()
    private let cache = NSCache<NSURL, UIImage>()

    private init() {
        cache.countLimit = 160
        cache.totalCostLimit = 80 * 1024 * 1024
    }

    func image(for url: URL) -> UIImage? {
        cache.object(forKey: url as NSURL)
    }

    func insert(_ image: UIImage, for url: URL) {
        let cost = Int(image.size.width * image.size.height * 4)
        cache.setObject(image, forKey: url as NSURL, cost: cost)
    }
}

/// 带内存缓存、自动取消的异步网络图片视图（封面 / 列表缩略图）
struct RemoteImage: View {
    let url: URL?
    var contentMode: ContentMode = .fill

    @State private var image: UIImage?
    @State private var isFailed = false

    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
            } else {
                LinearGradient(
                    colors: [Brand.navy.opacity(0.85), Brand.deepBlue.opacity(0.75)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .overlay {
                    if isFailed || url == nil {
                        Image(systemName: "photo")
                            .font(.system(size: 22, weight: .regular))
                            .foregroundStyle(.white.opacity(0.55))
                    } else {
                        ProgressView()
                            .tint(.white.opacity(0.8))
                    }
                }
            }
        }
        .task(id: url) {
            await load()
        }
    }

    private func load() async {
        guard let url else {
            image = nil
            isFailed = true
            return
        }
        if let cached = ImageMemoryCache.shared.image(for: url) {
            image = cached
            isFailed = false
            return
        }
        image = nil
        isFailed = false
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            try Task.checkCancellation()
            if let loaded = UIImage(data: data) {
                ImageMemoryCache.shared.insert(loaded, for: url)
                image = loaded
            } else {
                isFailed = true
            }
        } catch is CancellationError {
            // 滑出屏幕时静默取消
        } catch {
            isFailed = true
        }
    }
}
