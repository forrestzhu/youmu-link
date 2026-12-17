# YML-038：发布 YM_Link 0.2.0 源码、双平台制品和更新清单

Status: done
Workflow: maintenance
Requires-Device: no
Tests: scripts/harness.py verify、desktop::capture、Swift 模型、Windows 与 macOS 原生 CI 及发布包摘要检查

## Scope

按用户发布指令合入 [YML-036](../YML-036-desktop-020.md) 与 [YML-037](../YML-037-mirror-idle.md) 的实际实现。在公开仓库使用同一 main 提交的两平台构建，核对签名清单、安装包与归档，发布后交给游目官网任务 YM-503。保留以往版本与协议，不修改 GitHub 账单。

## Acceptance

- [x] 实际源码已推送，Linux、Windows 和 macOS 构建与验证均通过。
- [x] 0.2.0 版本和提交一致，二进制、校验和及更新签名独立验证。
- [x] 公开 Release 标签指向构建提交，匿名可读，官网取得同版元数据。

## Verification

先运行 harness verify 和 Swift 测试，查看本地变更与嵌入的公钥。以 GitHub Actions 原生安装和启动测试、下载摘要、包内许可与本地签名验证为准。发布前验证草稿，发布后逐项检查公开下载与 latest 清单，最后核对 main 远端。

## Evidence

已有开发预览 0.1.0，main 初始为 f0c1e47。0.2.0 候选分支 4bd0035 上另有本机录屏授权和静止画面修复，纳入本次核验。

本机 macOS arm64 的首轮 verify 因运行中的 YM_Link 占用 UDP 发现端口失败。确认无活动连接，正常退出客户端后复跑通过，已重开应用。Python 50 项、Rust 113 项通过，2 项默认忽略。另跑真实硬件 H.264 编码的合成帧测试 1/1，Swift release 测试 13/13。未采集屏幕。签名端导出的公钥与内置公钥一致。

专项 CR 覆盖 4bd0035 至 34d813e 的本地变化。镜像周期关键帧问题及回归见 [YML-037](../YML-037-mirror-idle.md)。录屏授权按钮与实际采集分离，复核拒绝、再次激活、撤权和已授权分支。修正授权后仍提示首次请求的中英文文案。Swift release 再次通过 13 项。旧候选不用于发布。

a906a84 的安装器复核发现 Windows 安装标题、Mac 映像卷标和说明仍标注旧开发预览。先让脚本测试检出两处不符（8 项中 2 项失败），改为取构建版本。保留原 Inno AppId、安装路径、许可和系统签名提示。8/8 通过。仅使用修正后同一提交的制品。

### 0.2.0 发布回执

- [发布版本 v0.2.0](https://github.com/forrestzhu/youmu-link/releases/tag/v0.2.0)，2026-12-17 01:12:11 UTC，Release ID 485682880。标签与两个平台的 BUILD-INFO 均对应 `3d7b3c75d9d93ec6feb9a45f5ac9f0d9eca9c7a3`。此前 0.1.0 预览保留。
- [GitHub Actions](https://github.com/forrestzhu/youmu-link/actions/runs/49946509961) 已通过 Linux、Windows x64、macOS Apple Silicon 的测试与打包，[密钥扫描](https://github.com/forrestzhu/youmu-link/actions/runs/49946510147)通过。最终本机 verify 通过，包含 51 项 Python 测试，Swift 13 项通过，另以同一提交复建 DMG 并挂载检查。
- 从成功的 GitHub 构建提取原始资产。逐份复核外层归档、四份 SHA-256 文件、ZIP 内平台、版本、源码和许可。Mac 的下载版 DMG 只读挂载后严格验签，卷内说明为 YM_Link 0.2.0，应用文件和 ZIP 逐一相同。Windows 由原生 CI 完成安装、启动、覆盖和卸载。
- 发布前核对草稿九项资产。发布后匿名回读标签、latest、四个整包、四个校验文件和更新清单，全部与签发时一致。使用应用内公钥验证签名，签名内容匹配 Windows 安装程序和 Mac ZIP。Windows 未签 Authenticode，Mac 为临时签名且未公证。
- 官网任务 YM-503 已取得下列固定版本数据。0.1.0 用户首次升级仍需手动安装。实际电脑与头显镜像、Windows 实机同网及下一版本端到端升级不属于本次发版结果。

| 制品 | 字节 | SHA-256 |
| --- | ---: | --- |
| windows-x64 installer | 52127379 | `56dc13e569366d074eeb8feeaa90b855c1d318930fc63a7da196f4a834ed06bd` |
| windows-x64 archive | 72129124 | `5e81e7b30defaf567f65302ed8d0a81971560e6a50590526bf2040bc20ed016c` |
| macos-arm64 installer | 4188156 | `5fcb789bb3bba2f02a98b1c13b45920a86c32cd4324ee80024c36adb5aa88eb8` |
| macos-arm64 archive | 3428878 | `3f1a19badc1a7304d6120964f61b54c2f9bf5d608b4e5e1f97d05fa378689b47` |
| ym-link-update.json | 517 | `1a6dc1c74bffb707f1734a1d8df30c7b725148ccdbc73bcae9aba932fd872377` |

## Next

保留本版作为升级基线。实际设备和下一版升级验证继续由 YML-036 与 YML-037 跟进。
