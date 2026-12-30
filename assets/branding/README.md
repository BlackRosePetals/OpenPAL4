# OpenPAL4 游戏和启动器图标

导出使用三份美术输入：

- [标准版](openpal4-source.png)：保留冰蓝云纹、深蓝「仙剑」、紫色「四」和底部 OPEN，外沿透明。Android、iOS、Linux/R36S 和桌面大图使用这张原图。
- [小尺寸版](openpal4-small.png)：简化纹饰、加大主字并使用实心 OPEN，仅用于 Windows ICO 和 macOS ICNS 的 16–64 **像素**帧。
- [Switch 方形版](openpal4-square.png)：直角边框铺满四角，不加圆角、留白或底板。

在 Windows 上运行 `pwsh -File assets/branding/export-icons.ps1` 可重新导出下表资源。
加 `-Check` 可核对仓库中各平台文件与导出结果是否逐字节一致，不写文件。
导出只用于换图，平台构建直接使用仓库中的成品，不依赖 PowerShell 或原版游戏文件。

| 平台 | 使用位置 |
| --- | --- |
| Windows VK、RW | `openpal4-source.ico`，16–256 px 共 10 档。两种 EXE 均嵌入资源 102；VK 的 Win32 启动器和 SDL 游戏窗口分别设置大小图标，RW 沿用原有 0x66 加载路径。 |
| Linux | `openpal4.png`，256 px。桌面 Tk 和 SDL 从应用目录读取；R36S 包另存为 `images/PAL4VK.png`，用于前端菜单。 |
| Android | `launcher/ports/android/res/drawable-xxxhdpi/ic_launcher_foreground.png`，标准版原图，沿用 432 px 透明前景和每边 112 px 安全区。圆形和普通图标共用自适应图层。 |
| HarmonyOS | AppScope 的 `app_icon.png` 与 Linux 共用标准版 256 px PNG。 |
| iOS | `openpal4-ios.png`，1024 px、不含 Alpha，由 actool 生成应用图标；AltStore / SideStore 也引用此文件。 |
| macOS | `openpal4.icns`，16–512 pt 各含 1× 和 2×，Apple Silicon 和 Intel 包共用。 |
| Switch | `openpal4.jpg`，256 px 基线 JPEG。NRO 的 hbmenu 图和 NSP 的 HOME 图分别打包；只换 NRO 不会更新已安装的 HOME 图。 |

Apple 工作流从最终 IPA 提取 iPhone、iPad 两张图标，与 1024 px 输入图缩小后比对；两种 Mac ZIP 内的 ICNS 必须与导出文件逐字节一致。

换图时连同相应母图一起更新各端的导出文件。Android 背景色仍由
`launcher/ports/android/res/values/launcher_icon_colors.xml` 定义，iOS 在透明角落补浅蓝底色，由系统裁切。
