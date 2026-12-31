# datawhale · Datawhale 文章阅读器 (iOS SDK 27.0)

把 Datawhale 公众号/官网的全部文章装进 iPhone，离线也能读。App 名为 **datawhale**，图标取自 Datawhale 公众号头像里的那条鲸鱼。

## 功能特性
- **完整文章库**：内置 Datawhale 官方资讯库 **689 篇**文章（综合 312、AI新闻早知道 348、AI+X高校行 14、社区故事 10、DeepSeek微学习 4、青少年AI 1），每篇包含标题、作者、封面、摘要与完整正文，随 App 离线打包，无需联网即可阅读文字。
- **苹方排版**：界面与阅读页统一使用苹果「苹方」（PingFang SC）字体；阅读页提供 **纸感 / 白色 / 夜间** 三种主题，字号 **15–24 pt** 可调，切换主题或字号不丢失阅读位置，偏好自动记忆。
- **沉浸阅读**：参考 Apple Books / 公众号排版，标题分级、引用、代码块、表格、提示框、折叠块、图集、视频与附件卡片都有对应样式；正文里的外链用系统浏览器打开，不在阅读页内跳转。
- **首页体验**：顶部分类筛选（带篇数）、关键词搜索（标题 / 作者 / 分类）、推荐排序（置顶优先）/ 最新发布 / 最早发布；文章卡片显示封面、分类、标题、摘要、作者、日期与预计阅读时长，置顶文章带「置顶」角标。
- **收藏与分享**：阅读页右上角书签一键收藏，收藏页支持左滑取消；支持系统分享面板，也可一键在 `datawhale.cn` 查看原文。
- **图片缓存**：封面内存缓存 + 自动取消加载；正文图片由 WKWebView 缓存，读过的文章离线时图片依然可见。
- **深浅色适配**：首页、收藏页自动跟随系统浅色 / 深色模式，阅读页主题独立可调。

## 数据来源与抓取脚本
- 列表：`GET https://backend.datawhale.cn/api/article/v2/list?page=<n>&size=64&sort=stickyPrior,publishTime,desc&onShelve=true`
- 详情：`GET https://backend.datawhale.cn/api/article/v2/query?id=<id>` → `contentUrl`（DipWAP JSON / 少量 WST 文本）
- `tools/fetch_articles.py`：按上述公开接口抓取全部文章到 `tools/cache/`（支持断点续传、gzip、失败重试）。
- `tools/build_articles.py`：把 DipWAP 富文本 JSON 转成语义化 HTML（标题、列表、表格、代码块、提示框、折叠块、图集、视频、附件、选择题等），并输出 `DatawhaleReader/Resources/articles.json`（约 6.3 MB）。

重新生成数据：
```bash
python tools/fetch_articles.py
python tools/build_articles.py
```

## 目录结构
- `DatawhaleReader/DatawhaleReaderApp.swift`：应用入口
- `DatawhaleReader/Models/Article.swift`：文章 / 分类 / 排序模型
- `DatawhaleReader/Models/AppTheme.swift`：品牌色与苹方字体扩展
- `DatawhaleReader/Models/ReaderTheme.swift`：纸感 / 白色 / 夜间主题
- `DatawhaleReader/Services/ArticleStore.swift`：内置文章库加载、筛选、搜索、排序、收藏
- `DatawhaleReader/Services/ArticleHTMLBuilder.swift`：阅读页 HTML 模板（苹方 CSS、三种主题变量）
- `DatawhaleReader/Services/ArticleWebView.swift`：WKWebView 封装（字号 / 主题热切换、外链拦截）
- `DatawhaleReader/Services/RemoteImage.swift`：封面异步加载与内存缓存
- `DatawhaleReader/Views/HomeView.swift`：首页（分类、搜索、排序、文章列表）
- `DatawhaleReader/Views/ArticleCardView.swift`：文章卡片
- `DatawhaleReader/Views/ArticleDetailView.swift`：阅读页与字号 / 主题设置面板
- `DatawhaleReader/Views/FavoritesView.swift`：我的收藏
- `DatawhaleReader/Resources/articles.json`：689 篇文章离线数据
- `DatawhaleReader/Assets.xcassets/AppIcon.appiconset/AppIcon.png`：鲸鱼 App 图标（1024×1024）
- `project.yml`：XcodeGen 工程描述（iOS 27.0）
- `.github/workflows/build-ipa.yml`：GitHub Actions 自动构建（自动选择运行器上最新的 Xcode，以 `IPHONEOS_DEPLOYMENT_TARGET=27.0` 构建并校验 `MinimumOSVersion=27.0` 后打包发布 Release）
- `codemagic.yaml`：Codemagic 云 Mac 备用构建配置
- `ExportOptions.plist`：企业证书打包配置

## 自动构建与安装
1. 向仓库推送 `v*` 标签（或手动触发 `Build iOS IPA` 工作流）。
2. 工作流在 `macos-26-intel` 运行器上自动挑选最新的 Xcode（当前为 Xcode 26.6 / iPhoneOS 26.5 SDK），`xcodegen generate` 生成工程，按 `IPHONEOS_DEPLOYMENT_TARGET=27.0` 做 Release 无签名打包，产物 `MinimumOSVersion=27.0`，生成 `datawhale-v1.0.0.ipa`。
   - 说明：GitHub 托管运行器中只有 arm64 的 `xcode-27` 镜像带 iPhoneOS 27.x SDK，本账号排队 15 分钟仍无可用机器（被系统取消），因此与 LifeweekReader 一致，用最新 Xcode 以 iOS 27.0 部署目标构建。若你的仓库能调度到 `xcode-27`，把 `runs-on` 改为 `xcode-27` 即可直接用 iPhoneOS 27.x SDK 构建；也可以使用 `codemagic.yaml` 在 Codemagic 的 M2 机器（`xcode: latest`）上构建。
3. 构建完成后 IPA 上传到 Actions 产物，并自动发布到 GitHub Release。
4. 下载 Release 中的 `datawhale-v1.0.0.ipa`，使用企业证书签名工具（如爱思助手 / TrollStore / 自签工具）签名后即可安装；最低系统版本为 **iOS 27.0**。

## 在 macOS 本地构建
```bash
brew install xcodegen
xcodegen generate
open DatawhaleReader.xcodeproj
```
在 Xcode 中选择你的签名 Team 后 Archive 即可；也可直接运行 `Build iOS IPA` 工作流里的 `xcodebuild` 命令产出无签名 IPA。
