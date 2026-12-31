# Datawhale 阅读器 1.1

[下载 datawhale-1.1.ipa](https://github.com/aapacee/DatawhaleReader/releases/download/v1.1/datawhale-1.1.ipa) · [查看发布说明](https://github.com/aapacee/DatawhaleReader/releases/tag/v1.1)

## 1.1 新增与改进

- **原生底栏**。改用 SwiftUI 系统标签栏，阅读、收藏、足迹、搜索四项并排。打开文章后自动隐藏底栏，返回书库时恢复。
- **长按收藏**。长按首页精选卡片、文章列表项或正文标题，即可收藏或取消收藏。电脑浏览器预览也支持右键操作。
- **书库扩充至 798 篇**。收录 115 篇 Datawhale 公众号文章和 683 篇官网文章，列表和正文均标明来源。新增 12 月 31 日的《跨年必读！马斯克、李飞飞转发的硅谷爆文！》，原始封面和 11 张文内图片可离线查看。
- **封面与排版**。用文章封面或文内配图替换通用插画，去掉预计阅读时长，保留发布日期和续读进度。

## 使用与安装

- 下载 **datawhale-1.1.ipa**，自行签名后安装。使用 iOS 27.0 SDK 构建，最低系统版本为 iOS 27.0。
- 本版使用独立应用标识 `com.enterprise.datawhale.reader.preview`。按此标识安装时可与 1.0 并存，旧版收藏和阅读进度不会自动迁移。建议保留旧版。
- 公众号存档仅覆盖部分日期。启动时会检查公开订阅并补充近期文章。内置文字和封面可离线阅读，部分正文图片需要联网加载。

## 阅读体验

支持按标题或正文搜索、足迹、收藏和续读。阅读页使用苹方，可调整字号和行距，切换纸张、纯白和夜间主题。

## 构建

打开 DatawhaleReader/Resources/index.html 可在浏览器中预览内置文章。浏览器使用顶部菜单，SwiftUI 原生标签栏与自动同步需要运行 iOS 应用。

使用 Xcode 27.0 和 XcodeGen 在本地构建。GitHub Actions 在推送与应用版本一致的标签时检查安装包并发布。
