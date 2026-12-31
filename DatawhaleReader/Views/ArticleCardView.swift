import SwiftUI

/// 首页文章卡片
struct ArticleCardView: View {
    let article: Article

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topLeading) {
                RemoteImage(url: article.coverURL)
                    .frame(maxWidth: .infinity)
                    .frame(height: 172)
                    .clipped()

                if article.isPinned {
                    Text("置顶")
                        .font(.pingFang(11, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Brand.coral, in: Capsule())
                        .padding(10)
                }
            }
            .frame(height: 172)
            .clipped()

            VStack(alignment: .leading, spacing: 8) {
                Text(article.category)
                    .font(.pingFang(11, weight: .medium))
                    .foregroundStyle(Brand.blue)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Brand.blue.opacity(0.11), in: Capsule())

                Text(article.title)
                    .font(.pingFang(17, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                if !article.intro.isEmpty {
                    Text(article.intro)
                        .font(.pingFang(14))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }

                HStack(spacing: 6) {
                    Text(article.author)
                        .lineLimit(1)
                    Text("·")
                    Text(article.date)
                    Spacer(minLength: 8)
                    Image(systemName: "clock")
                        .font(.system(size: 11, weight: .regular))
                    Text("\(article.readMinutes) 分钟")
                }
                .font(.pingFang(12))
                .foregroundStyle(.tertiary)
                .padding(.top, 2)
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)
            .padding(.bottom, 14)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.cardStroke, lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: 4)
    }
}
