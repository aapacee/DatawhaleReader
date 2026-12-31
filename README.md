# Datawhale 阅读器 1.0

[下载 datawhale-1.0.ipa](https://github.com/aapacee/DatawhaleReader/releases/download/v1.0/datawhale-1.0.ipa)

使用 iOS 27.0 SDK 构建，支持 iOS 27.0 及以上版本的 iPhone。IPA 需要自行签名后安装。

## 阅读与同步

- 内置 20 篇 Datawhale 公众号文章，覆盖 2026 年 12 月 14 日至 31 日。
- 启动时检查 Wechat2RSS 公开订阅，按文章编号去重并保存新正文。订阅只提供近期文章，无法补齐全部历史文章。正文可离线阅读，外部图片需要网络。
- 支持标题和正文搜索、收藏、足迹与续读。阅读页使用苹方，可调整字号和行距，切换纸张、纯白和夜间主题。

## 构建

打开 DatawhaleReader/Resources/index.html 可以在浏览器中预览内置文章。自动同步需要运行 iOS 应用。

使用 Xcode 27.0 和 XcodeGen 在本地构建。GitHub Actions 在推送与应用版本一致的 v 开头标签时构建 IPA，检查 Mach-O 的 SDK 版本并发布到 Releases。
