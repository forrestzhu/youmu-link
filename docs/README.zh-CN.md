# YM_Link

<img src="../assets/app-icon/ym-link.svg" width="96" height="96" alt="YM_Link 应用图标">

**把电脑上的内容，带进你的私人影院。**

YM_Link 是 Youmu VR Player（游目）的 Windows / macOS 桌面伴侣，与 Meta Quest 3 / 3S 通过局域网连接。

[**下载 YM_Link**](https://youmu.forrestzhu.com/zh/ym-link/#download) · [最新版本](https://github.com/forrestzhu/youmu-link/releases/latest) · [安装说明](engineering/DISTRIBUTION.md) · [English](../README.md) · [游目官网](https://youmu.forrestzhu.com/)

[在 Meta 商店获取游目](https://www.meta.com/experiences/youmu-vr-player/1376678865521014/) · [游目技术手记](https://youmu.forrestzhu.com/blog/)

![Windows / macOS 与 Quest 3 / 3S 上的游目通过加密局域网连接，四位配对，无云端中继；只共享所选目录，在头显浏览、播放或传输影片。屏幕镜像仍为实验功能。](assets/ym-link-overview-v2.png)

- **电脑片库，头显直接看。** 只共享你选择的目录，在游目内浏览、直接播放，或传输到头显稍后观看。
- **把桌面放上大屏。** 选择显示器进行镜像，可附带系统音频。镜像仍属实验功能，真实采集、Quest 播放与音画同步继续验证中。
- **四位配对，局域网加密。** 同网发现、首次短码确认、保存信任后重连；YM_Link 无需账号或云端中继。

头显需使用支持 **YM_Link 协议 v4** 的游目构建；当前 Meta 商店版本兼容性未验证。

安装并打开两端 → 连接同一局域网 → 在游目打开 YM_Link，输入四位码 → 电脑添加共享目录。

头显需使用支持 YM_Link 协议 v4 的游目构建；当前 Meta 商店版本的兼容性尚未验证。

支持 Windows x64 和 Apple 芯片 Mac（目标 macOS 14+）。Windows 版尚未做开发者签名，Mac 版采用临时签名且未公证。Intel Mac、Windows ARM64 与旧版目标系统未完成兼容性验收；外部媒体来源适用游目的使用权益要求。实际构建与安装说明见[下载指南](engineering/DISTRIBUTION.md)；Quest 影片播放仍需进一步硬件验证，实测边界见 [STATUS](STATUS.md)。

[反馈问题](https://github.com/forrestzhu/youmu-link/issues) · [开发指南](engineering/DEVELOPMENT.md) · [文档索引](README.md) · [Apache-2.0](../LICENSE) · [第三方许可](../THIRD_PARTY_NOTICES.md)

从 0.2.0 起，YM_Link 默认从 GitHub 检查更新。可在应用中关闭自动更新，或在退出前取消待安装的更新。已发布的 0.1.0 需要手动升级一次。[更新说明](engineering/DISTRIBUTION.md#desktop-update-channel-020)
