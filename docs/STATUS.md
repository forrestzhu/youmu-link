# 当前进度

更新：2026-12-26。仅记录最近实测事实、未关闭问题与下一步；详细证据见任务。

[YML-042 0.2.1 发布](tasks/archive/YML-042-release-021.md) done。[v0.2.1](https://github.com/forrestzhu/youmu-link/releases/tag/v0.2.1) 已设为最新稳定版。752a48b 三平台 CI、九项资产回读、签名更新清单验证通过。Mac 0.2.0 副本经公开入口升级成功，Windows 0.2.0 更新代码下载并验证安装包，实机自动安装未测。

[YML-041 Windows 连接警告](tasks/archive/YML-041-windows-background-alert.md) done。Windows 后台警告移至连接区，两轮独立 CR 后已解决两端轮询间消息互相覆盖。[1158b93 Windows CI](https://github.com/forrestzhu/youmu-link/actions/runs/51724300385/job/159898391553) 主窗、构建、启动和打包通过。本机 verify、Swift 及 Mac 同签名更新启动通过。已纳入 0.2.1。

[YML-040 macOS 后台弹窗](tasks/archive/YML-040-macos-background-alert.md) done。后台连接警告改在连接区显示，手动连接保留具体反馈。回环、Swift 15 项和 verify 通过，本机同签名更新启动，配置未变。截图无法唯一定位历史触发源，真机长期复现未验证。

[YML-039 README 互链](tasks/archive/YML-039-readme-youmu.md) done。中英文导航已加入游目商店与技术手记，三个地址回读通过。

[YML-038 0.2.0 发布](tasks/archive/YML-038-release-020.md) done。[v0.2.0](https://github.com/forrestzhu/youmu-link/releases/tag/v0.2.0) 已公开，三平台检查和双平台打包通过。标签指向 3d7b3c7，九项公开资产全部回读，更新清单签名有效。0.1.0 需手动升级。

[YML-037 静态镜像](tasks/YML-037-mirror-idle.md) 本地 0.2.0 已以相同签名更新重启。合成像素硬编码、周期关键帧和 verify 通过，Mac 与 Quest 的实际画面待验。

[YML-036 本机复核](tasks/YML-036-desktop-020.md#本机镜像与共享复核) 已安装固定开发签名的本机版，未连接头显时也可申请录屏，授权不启动分享。Swift 13 项和完整 verify 通过。已重置本应用旧录屏记录，实际新授权与镜像待用户确认。

[YML-036 桌面 0.2.0](tasks/YML-036-desktop-020.md) verifying。候选接入签名更新检查、退出安装和双平台加密读基准。两轮独立审查、两平台原生 CI、Mac 后端与 Quest 3S 互操作通过。CI 中位吞吐较旧版下降约 5% 到 7%。4bd0035 在本机完成打包、安装与窗口启动，授权后 Quest 3S 首次发现和重新进入发现均通过。Windows 实机到头显和在线升级仍待验。

[YML-034 托盘菜单重设计](tasks/YML-034-tray-menu-redesign.md) 原生实现完成（verifying，待用户实际托盘自验 + 三平台 CI）：用户确认 demo 后按 klip Fluent shell 规格实现 Windows 自绘 WPF 弹窗（状态头 / 打开 / 退出，深浅跟随系统、高对比度降级、键盘导航、托盘锚点上方定位）与 macOS NSStatusItem 同语义菜单（不改关窗即退出生命周期）。四轮独立 subagent CR 共 21 项属实发现全部修复复核（含 DpiForMonitor 签名、NotifyIcon 锚点恒零、行模板缺 ContentPresenter、macOS 测试构造不可编译等 P1，及测量宽度、status_* 键漂移防护、负原点定位等加固），每轮均实跑/复核 Windows 测试套件；Windows 全部测试 PASS、Release 重构建通过、`harness verify` 除已安装版占 UDP 47610 的既有环境项外全绿；swift test 随 CI。混合 DPI 定位、长按右键 >350ms 重开边界与 fps/码率极端舍入差异如实记录，实际托盘交互按先例由用户自验。

当前安装版已更新至8789d24成功CI完整载荷，包含配对波纹初始化闪退修复及此前文件首读修复；747文件 /配置保持 /startup与实际主窗口启动通过。闪退的生产BAML相同异常已RED→GREEN，双轮CR属实问题闭环，见[YML-032](tasks/archive/YML-032-taskbar-context-crash.md)；大文件实际解码边界仍见[YML-031](tasks/YML-031-file-version-read.md)。此前Quest无调试器名称 /Windows识别及配对前取消已通过；完整认证 /Known /重启恢复仍未签，原失败保留，见[YML-023](tasks/YML-023-encrypted-identification.md)。

用户授权的历史邮箱修正已完成：20 个既有提交的 author / committer 均统一为目标邮箱，20 个文件树不变，16 个提交号变化；旧记录中的提交号见[旧 → 新映射](evidence/2026-10-27-history-email-rewrite.md)。

YML-035 文件读取吞吐（与游目 YM-335 配对）：`Read` 块 16 384 → 32 512、句柄缓存（同句柄前后校验，1 s 按路径重开核对替换）、文件请求 32 项排队 + 控制队列 permit 后再读盘、长度与密文一次写出；协议 v0.7 字段不变，旧桌面以 `invalid_request` 让新 Quest 回退 16 K。core / desktop 全部测试通过（新增 3 项、改 2 项），回环基准深度 1 = 38 MB/s、深度 4–16 ≈ 70 MB/s；真机 Windows / macOS ↔ Quest Wi-Fi 与 2 倍速实测 not-run，见 [YML-035](tasks/YML-035-file-read-throughput.md)。

## 当前制品与服务

| 项目 | 最近实际记录及边界 |
| --- | --- |
| [YML-032 任务栏右键时闪退](tasks/archive/YML-032-taskbar-context-crash.md) | done：生产BAML复现同样冻结动画异常，Transform改为同Style Setter后通过；R1两项测试问题修复并先推8789d24，再R2无新增。完整Python47 /Rust120、Windows构建与三平台CI通过；同源8.0.32完整安装更新、747文件 /配置 /startup /主窗口与监听正常，新增匹配崩溃0。真实鼠标右键未由agent操作，不使用Computer Use、不索要重复复现。 |
| 仓库 | GitHub public `forrestzhu/youmu-link`，2026-10-27 用户明确授权 Apache-2.0 开发预览；匿名 API / LICENSE 200、私下漏洞报告 enabled=true。历史邮箱已统一，未追加历史正文 / 旧运行记录清理，不自动发布正式 Release。 |
| 设计与实现基线 | 用户授权基于现有 demo 实现，M1 通过；[YML-001](tasks/archive/YML-001-bootstrap.md) 归档。按 [ADR-0002](engineering/decisions/0002-native-desktop.md) 改为 macOS SwiftUI / AppKit 原生界面 + Rust 后端，取代桌面 Tauri 方案。 |
| Rust 核心 | UDP 发现 / 三端口回退、Noise XX、SPAKE2、系统身份与信任、capability 授权文件服务。rescan 单路由失败不阻断其余探测，新增 2 项真实 UDP 回归；核心 Windows 46 / Mac 41 项通过。当前应用协议v4 /四位配对，发现v1与transport-v2保持；1147 Quest真实LAN core链已通过，原生Mac当前补正常断开反馈回归。 |
| Rust 桌面后端 | C ABI + 单设备状态、取消 / 重连、16KiB 停等 Ack 传输；读写与文件工作分别调度，慢磁盘 / socket 不阻塞停止指令。文件工作每连接 4 项、真实 I/O 跨连接全局 4 项；同连接传输 id 不复用，防迟到确认误作用于新任务。 |
| 文件读取吞吐 [YML-035](tasks/YML-035-file-read-throughput.md) | verifying：32 512 B 块、句柄缓存、请求排队、单次写帧已实现并通过 core / desktop 测试与三轮独立 CR，回环 ≈70–94 MB/s；PROTOCOL v0.7。CI 三平台绿；Windows 安装版已更新至 af3b56a 并启动；Quest 端全量 22 例 E2E / 180 语言矩阵通过（YM-335）。用户原网络 2 倍速与起播实测、macOS not-run。 |
| macOS 原生应用 | macOS 15.8.2 arm64 / Xcode 26.3 云端：Rust100 passed/1 ignored、Swift6/6、静态重链接2/2、新图标/静态链接/ad-hoc签名/移位中英资源/DMG完整载荷通过（最新链环a438c0b）。本机26.3.1链环图标独立副本About实显通过；此前镂刻版About/Finder实显保留；此前288成员/138×2文案/许可/签名/路径独立包核验保留。此前 Mac 27.0.1 手工配对 / 4 MiB 下载为历史证据；新版人工窗口交互、Mac 14 / Intel not-run。 |
| Windows 原生应用 | 10-30 同步 `efe6f56` 后，Windows 11 Pro x64 build 26200 的完整 Rust 103 passed / 2 ignored、Python 36 passed / 2 skipped、WPF 模型 / 本地化 / 行模板 / ABI、Release 自包含目录与 smoke、系统 H.264 合成编码通过。实际窗口中英 / 显示器 / 四位前导零 / 取消、单机加密 Shares 查询与正常断开无误报通过；修复 CLI 配对协商前等待 stdin 的测试桩缺陷，临时信任清至 0。真实 Windows↔Quest LAN / 采集、Windows 10 / ARM64、安装器 / 签名 not-run。[报告](evidence/2026-10-30-windows-regression.md)、[YML-003](tasks/YML-003-windows-native.md)。 |
| 镜像 | Rust ScreenCaptureKit + VideoToolbox 硬件 H.264、系统 PCM 与加密分片、双端控制、持续背压降分辨率实现就位。首次开始必须本机确认；独立故障信号跨暂停 / 恢复保存，采集或初始化失败不能自动重启，对端不请求系统权限。真实硬件合成帧编码单测通过；真实采集 / 弱网切档、权限恢复、Quest 解码 / 音画同步 / 延迟仍 not-run。 |
| Windows 镜像 | Rust WGC / D3D11、CPU NV12 转换与系统 Media Foundation 软件 H.264、WASAPI loopback，复用 v3 AVCC / PCM 输出与双端控制。合成 HD 编码及实际 SPS 色彩标记检查通过；修复 WinRT 工厂缓存跨 apartment 销毁造成的反复启动崩溃。真实屏幕 / 系统音频采集及性能 not-run，不推断硬件编码性能。 |
| harness / CI | 97dacbd的[run41175348703](https://github.com/forrestzhu/youmu-link/actions/runs/41175348703)三平台及[gitleaks](https://github.com/forrestzhu/youmu-link/actions/runs/41175348707)全success；Linux /Windows /Mac完整测试、Windows WPF /ABI /Release /smoke /安装器 /ZIP、Mac Swift /签名 /DMG /ZIP及制品上传通过。本机串行完整门禁Python47 /3 skipped、Rust109 passed /2 ignored通过。此前公开制品的独立下载核验保留；用户追加授权后已手动发布 [开发预览](https://github.com/forrestzhu/youmu-link/releases/tag/v0.1.0-preview.20261030.1)，8个公开资产 digest / 大小及匿名下载回读通过，无 main 自动发版。见[分发记录](evidence/2026-10-30-distribution-home.md)。 |
| gitleaks 防泄漏 CI | `.github/workflows/gitleaks.yml` 于 push(main) / PR / 手动触发，SHA 锁定 gitleaks-action v3.0.0；push/PR 增量扫新提交、dispatch 全量历史（run 40624080000 扫 31 commits 通过），本地 26 commits 全量基线无泄漏，见 [YML-005](tasks/archive/YML-005-ci-gitleaks.md)。 |

## 当前工作与待验收

| 工作 | 当前结论 / 下一动作 |
| --- | --- |
| [YML-031 Windows 首次文件读取](tasks/YML-031-file-version-read.md) | verifying：冷首读误判Changed修复 /双轮CR /10项files /实际MP4读取 /三平台CI通过，安装版完整更新及startup通过；Quest目录版22E2E /180语言亦通过。用户追加自行装机测试，已同步main73cb59a并备妥该提交成功CI的Windows x64安装器（52,115,219bytes，完整校验通过）；当前安装版保持运行。实际用户视频解码保留待验，不再要求重复人工复现。 |
| [YML-030 设备配对状态](tasks/archive/YML-030-peer-status.md) | done：Windows设备行仅显示一处状态，可信未连接为“已配对”与绿色点 /轻微波纹，按钮保留真实连接操作。中英原生窗口 /动效时钟 /Release /真实ABI及新独立CR通过；899870c的CI41193929703三平台与gitleaks全success，Windows完整Rust117 /2 ignored与安装卸载复验通过。首轮卸载失败及本机占UDP47610失败保留；新版在dist/YM_Link，未替换当前安装版。 |
| [YML-029 Windows 托盘与退出](tasks/archive/YML-029-windows-tray.md) | done：X / Alt+F4 收起托盘，右键打开 / 退出、左键双击恢复，中英菜单同步；显式退出保留后台drain / 防重入。关闭RED→GREEN，不可见原生托盘 / 释放、Release / WPF / ABI和新独立CR通过。355871e的run41188794396三平台 / gitleaks全success，Windows117 /2 ignored /0 filtered与新托盘测试、发布启动 / 安装卸载smoke通过。开发版在 `dist/YM_Link`，未操作用户旧窗口；本机占端口失败保留，实际托盘交互用户自验。 |
| [YML-028 显示器预览 / 名称分区](tasks/archive/YML-028-monitor-card-sections.md) | done（修正）：上一轮把整卡淡蓝误当需求；现已改为上方预览灰 / 选中淡蓝、下方名称白底、中间全宽细线，保留单层蓝边。原生 / HTML同步，Release WPF / ABI /24张原生样本、独立输出 / 图标 / 路径隐私检查及新独立CR通过。用户正运行旧开发版，修正版另存 `dist/YM_Link-monitor-sections`，未操作或覆盖；完整门禁仍因旧版占UDP47610而失败，实际窗口由用户检查。 |
| [YML-027 显示器卡片追加验证 / CR](tasks/archive/YML-027-monitor-selection-cr.md) | done：用户追加的新独立CR无待修问题，本机新Release / WPF / BAML / ABI /24张原生样本检查通过。f51e700的run41184493604三平台与gitleaks全success；Linux Rust104、Windows117 /2 ignored、macOS110 /1 ignored均0 filtered，Swift9、原生启动smoke / 安装卸载 / DMG与ZIP通过。未操作用户窗口或覆盖安装版，保留历史本机失败和旧CI cancelled。 |
| [YML-026 显示器卡片原生落地](tasks/archive/YML-026-monitor-selection-native.md) | superseded by YML-028：整卡同色方向源于误读，用户已明确要求图标 / 名称分区；原生构建、YML-027三平台CI和CR等历史工程结果保留，不作为修正后视觉验收。 |
| [YML-025 显示器选择 HTML 原型](tasks/archive/YML-025-monitor-selection-demo.md) | superseded by YML-028：早期整卡淡蓝原型方向已修正，当前demo已同步上下分区 / 细分隔线；历史浏览器与门禁结果保留。 |
| [YML-024 本机虚假设备与新安装包](tasks/YML-024-self-discovery-filter.md) | verifying：本机多网卡修复8fdf714及动态新增/32的CR修复7ae881c均已推送；新增回归green、复审关闭。同产品源码a830d75的run41181994786三平台全success，Windows117 /2 ignored /0 filtered、Release /ABI /启动及两轮安装卸载通过；原安装包与校验记录保留。当前安装版已按用户要求覆盖更新至包含该修复的355871e，完整载荷与smoke通过，待设备列表实显。本机占端口失败保留，未发布新公开Release。 |
| [YML-023 加密连接前识别](tasks/YML-023-encrypted-identification.md) | verifying：两轮独立CR属实问题已关闭，runtime33项与三平台CI通过。安装版355871e完整载荷与smoke通过；补齐Private /LocalSubnet UDP发现规则后，实际Quest无调试器名称 /Windows识别及配对前取消通过。人工报码等待超时，完整认证 /Known /重启恢复待验；一次识别超时仍保留，测试已清理、桌面信任0、无新增匹配崩溃事件。 |
| [YML-022 VR 连接闪退](tasks/YML-022-windows-connection-crash.md) | verifying：系统记录与编译BAML回归复现Button→DockPanel；EventSetter修复55eef04已推送，回归 /独立CR /Release /ABI smoke与本机安装版实际启动通过。原组件备份保留，最新完整安装版更新见YML-023。首轮Rust bind OS10055，串行完整门禁107 passed /2 ignored通过；待真实VR重连。名称 /系统已按获批Demo在游目YM-332原生接入，UDP继续匿名。 |
| [YML-021 安装后启动与桌面图标](tasks/archive/YML-021-installer-launch-shortcut.md) | done：完成页立即打开与桌面快捷方式选项均默认勾选 / 可取消，静默安装不自启。57a9e0d 三平台 CI success，两轮真实安装（默认 /取消桌面任务）的完整载荷 / .lnk 目标 / 进程检查 / 原生启动 / 卸载清理通过；52,083,482 bytes 安装器已下载至 `dist/packages/ci-57a9e0d/`，SHA-256 / CRC / 元数据 / 许可 / 图标通过。保留 YML-020 修复，未签名；用户安装及交互完成页 /升级记忆 not-run，未覆盖既有安装。 |
| [YML-020 Windows 显示器名称](tasks/archive/YML-020-windows-display-names.md) | done：已修复后端固定 Display n，按各 GDI 源的活动 monitor 提取 PnP 型号；本机实际窗口 / Release C ABI 已显示 HWV6446（3840×2160）及 RTK1600（1600×2560）。四项新回归、本机完整门禁（Rust107 /2 ignored、Python47 /3 skipped）、独立审查及 ffe9ce5 /57a9e0d 两次三平台 CI 通过；最终安装包合并 YML-021 已取回核验。首轮并行检查端口占用保留记录，未恢复性能排查。 |
| [YML-019 Windows 安装包取回](tasks/archive/YML-019-latest-windows-package.md) | done（历史交付）：已取回 f9df8d3 同源 CI 的 Windows x64 EXE / ZIP，与当时 main 产品 / 依赖 / 打包代码一致；本机及独立代理完整 SHA-256、ZIP CRC / 元数据 / 279 份依赖许可 / 安装器图标通过。安装器52,118,106 bytes、未签名，位于忽略入库的 `dist/packages/ci-f9df8d3/`；后继显示器修复和安装体验由 YML-020 /021 更新。 |
| [YML-018 Windows UI 对齐](tasks/YML-018-windows-ui-alignment.md) | 实现 /CI通过，用户机验收blocked：按Mac对齐侧栏、原生分段导航、显示器卡片与三页空态，统一WPF控件。f9df8d3 Windows103 /2 ignored、生产XAML双语两尺寸24状态 /12图抽检、真实ABI、Release /安装启动卸载通过；新版包已生成。待Windows11电脑上线补默认宽窗 /实际键盘 /高对比；YML-017性能排查保持暂停。[记录](evidence/2026-10-31-windows-ui-alignment.md)。 |
| [YML-017 Windows 性能排查](tasks/YML-017-windows-idle-performance.md) | blocked（用户要求暂停，待实际连接VR后通知继续）：安装版激活后两段约61s平均0.87%单核；后继开发版恢复前台30s约67.73%单核（16线程归一化4.23%）。两次热线程栈经过UIA同步派发，观察干扰尚未排除；对照被并行任务关闭进程打断。已停止测量 / 窗口操作，未改产品代码，不宣称根因或真实性能验收通过。[报告](evidence/2026-10-31-windows-idle-performance.md)。 |
| [YML-016 共享路径显示](tasks/archive/YML-016-share-path-display.md) | done：普通盘符 / UNC 展示修复 `9583921`；用户追加独立 CR 的 1 P2（尾点 / 尾空格目录复制歧义）已修复，6 项边界回归 red→green、复审关闭。本轮完整门禁（Rust103 /2 ignored、Python47 /3 skipped）、WPF / Release / ABI / smoke 通过，最终主窗口已启动、配置校验不变；文件页回读时用户 Esc 停止自动化，本轮最终文件页回读 not-run。原始路径与授权保留，未替换已安装版本或公开 Release。 |
| [YML-015 GitHub 首页图](tasks/archive/YML-015-readme-hero.md) | done：内置 imagegen 生成暖白 / 蓝金 3D 设备示意图，第二轮增大辅助文字并加深实验说明；中英 README 已接入。850px 明暗背景与独立审阅通过，390px 缩略图细节需打开原图；完整替代文本与原 SVG 保留。实现 dd22349 已推送且 strict 门禁通过，未改应用或官网。 |
| [YML-014 Windows 安装包](tasks/archive/YML-014-windows-performance-package.md) | done（安装包准备）：10-31 本机最新 main Release / WPF / 真实 ABI / 启动 smoke、许可与 ZIP 校验通过；已取得并校验 run41085401188 的 Windows x64 EXE（源码5e85961，与当前main产品 / 依赖 / 资源 / 打包脚本一致，仅文档不同），CI 安装 / 启动 / 卸载通过，完整 SHA 与许可保留。待用户自行安装后实测空闲 CPU / 内存及交互后回落；未以 Mac 修复或 CI 代签 Windows 性能。 |
| [YML-013 空闲 CPU](tasks/archive/YML-013-idle-cpu.md) | done：重复发布引发SwiftUI持续布局已修复（9da3eda），两轮独立CR / 完整门禁通过。用户允许钥匙串后，最终签名版完整启动，含页面交互后静置的三段共90s平均CPU约0.144%，5s采样主线程全部正常等待，三页面响应通过；Python47 / Rust100（1 ignored）/ Swift9、构建与签名核验保留。数小时 / 真实镜像性能另验。[报告](evidence/2026-10-30-idle-cpu.md)。 |
| [YML-012 原标与Link](tasks/archive/YML-012-link-logo.md) | done：右侧加宽留白蓝金链环已正式采用。资源/原生/安装器与a438c0b三平台CI通过；本机受占端口两项在CI无过滤通过，About/GitHub实际显示已确认。官网YM-320已上线并通过三语桌面/窄屏及25目标TLS回读；未替换公开Release。见[记录](evidence/2026-10-30-linked-app-icon.md)。 |
| [YML-011 应用图标](tasks/archive/YML-011-app-icon.md) | done（历史镂刻版，视觉由YML-012后继替换）：用户选定第4个“镂刻”；正式SVG/PNG/ICNS/ICO、Mac/Windows/安装器及GitHub品牌引用完成。本机Python47/Rust100/Swift6、About/Finder实显及d6ccceb三平台CI/安装器通过；官网三语页眉已上线并通过25目标正常TLS回读。未替换既有公开Release。见[验收](evidence/2026-10-30-app-icon.md)。 |
| [YML-010 产品界面文案](tasks/archive/YML-010-product-copy.md) | done：AGENTS 补充三条克制文案约束，优先简洁操作、图标与按需帮助；保留无障碍、真实限制及明确适用边界。仅文档修改，harness check 与 diff 自查通过；后续界面改动按此执行。 |
| [YML-009 首页与安装包](tasks/archive/YML-009-distribution-home.md) | done：README / CONTRIBUTING / SECURITY英文优先并保留中文；Windows安装器 / Mac DMG及三平台真实CI、手动[公开预览](https://github.com/forrestzhu/youmu-link/releases/tag/v0.1.0-preview.20261030.1)已交付。[官网品牌下载](https://youmu.forrestzhu.com/ym-link/)已上线、首页可达，YM标识 / 平台图标、两轮CR / 24路由正常TLS字节核验 / Chrome实际DMG下载通过。[记录](evidence/2026-10-30-distribution-home.md)。main不自动发版。 |
| [YML-008 四位配对](tasks/archive/YML-008-four-digit-pairing.md) | **原生实现与组件验证通过**：四位v4、原位错码清空、自动提交与信任保持；Android1147的22E2E /171语言 /192视觉通过。正常断开误报及SwiftPM复用旧后端均已修，完整99 Rust /38 Python /6 Swift、真实重链与各增量双轮独立CR通过。6d613d0新app双方向原生配对 /Known重连 /共享目录各1/1，结束无误报，临时配对清理至0；[证据](evidence/2026-10-29-four-digit-native-relink.md)。真实录屏 /声音 /XR与Windows↔Quest LAN另验。 |
| [YML-007 配对与重复候选](tasks/archive/YML-007-pairing-discovery-regression.md) | done（桌面归并与原生配对）：同IP端口变化改为替换匿名行，认证清理历史行并保留可信身份；4项新回归、完整37 Python /78 Rust /1 ignored、Swift4与本机app构建启动通过。初轮端口占用 /超时保留；同一实现CI三平台单次重跑全success（首轮Mac容量取消保留）；Quest2339→原生Mac1/1真实组件配对 /Known重连通过，临时身份已清理；XR /实际录屏声音另验。[报告](evidence/2026-10-28-pairing-discovery-regression.md)。 |
| [YML-002 原生 macOS 实现](tasks/YML-002-macos-native.md) | verifying：双端控制、传输边界与弱网策略自动回归通过；真实屏幕 / 系统音频采集等待用户确认，弱网切档与 Quest 验收未完成。 |
| [YML-003 Windows 原生实现](tasks/YML-003-windows-native.md) | verifying：10-30 最新四位实现的 Windows 门禁 / 构建 / 原生窗口与单机配对通过，测试桩调用顺序缺陷已修复并经真实子进程回归、独立 CR；[最新证据](evidence/2026-10-30-windows-regression.md)。此前两轮 CR 的三项发现全部修复并复核，见 [Windows 两轮 CR](evidence/2026-10-27-windows-two-round-cr.md)。实际 Quest / LAN、文件播放与屏幕 / 音频仍待设备。 |
| [YML-004 开源与 CI](tasks/archive/YML-004-opensource-ci.md) | done 并归档：Apache-2.0 公开开发预览、匿名可读、私下漏洞入口、中英安全 / 贡献说明、三平台真实 CI 与双平台开发包全部闭环。CI 发现的 SDK / 扫描早退 / 中文资源问题均修复并经两轮审查和实际 GREEN，见[公开与云端证据](evidence/2026-10-27-public-launch.md)。 |
| [用户追加两轮 CR](evidence/2026-10-27-native-two-round-cr.md) | 完成：首轮 3 P2 / 1 P3、第二轮 2 P3，全部修复并复核关闭；覆盖端点 pin、采集 teardown、传输历史 / 连接交接、重复错误事件和测试桩换源续传。 |
| [YML-006 BeautifulRust 清理](tasks/archive/YML-006-beautifulrust-conformance.md) | done 并归档：两轮独立 CR 的 2 P2 / 2 P3 已修复并复核关闭（生产 unwrap 漏扫、FFI Safety、错误 / panic 文档）；仅修测试 socket 绑定解决既有 UDP 门禁失败。Python 37/37、Rust 74 passed / 1 ignored、定向 Clippy / rustdoc 通过；既有全量 lint 告警保留，业务 / 协议不变。见[两轮 CR 报告](evidence/2026-10-28-beautifulrust-two-round-cr.md)。 |
| 本地启动 | 用户手动启动已确认成功，CUA 已取得窗口。早期自动启动入口出现 SIGKILL 的原因不明，未据此修改应用生命周期或系统安全策略。 |
| 真实 LAN / Quest | 应用v4已与游目Kotlin集成；Quest3S1147与生产Rust core互操作 /文件seek /合成GPU和PCM通过，新Mac原生app双方向四位配对 /Known重连 /共享目录各1/1通过。原生结束无错误弹窗，临时配对清理至0；真实录屏 /声音 /XR与Windows↔Quest LAN尚未通过，见[YML-008](tasks/archive/YML-008-four-digit-pairing.md)。 |

## 下一步

Windows最新桌面回归 /三平台CI与安装版更新已完成，Quest3S已通过ADB在线；继续游目YM-332原生开发，再以最新双端实际运行包验收连接前识别、真实连接 /取消及已有会话保持。真实LAN、文件播放与录屏 /音频仍按对应任务验收，不以设备在线、本机协议桩、CI或合成编码代签。

YML-008四位实现、新app双方向原生组件与正常结束无误报均已通过，系统钥匙串阻塞已解除；6d613d0三平台CI及新增实际重链回归均已通过，最终记录按main严格门禁交付。真实录屏 /声音 /XR与Windows↔Quest LAN继续按对应任务验收，不能用组件或CI代签。

YML-007候选归并已交付，四位后继YML-008也已完成新app双方向组件复验。安装器 CI 已由 YML-009 验证；正式签名 /公证与公开发行按M6后续推进，见[ROADMAP](product/ROADMAP.md)。
