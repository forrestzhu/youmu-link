# YML-038：发布 YM_Link 0.2.0 源码、双平台制品和更新清单

Status: verifying
Workflow: maintenance
Requires-Device: no
Tests: scripts/harness.py verify、desktop::capture、Swift 模型、Windows 与 macOS 原生 CI 及发布包摘要检查

## Scope

按用户发布指令合入 [YML-036](YML-036-desktop-020.md) 与 [YML-037](YML-037-mirror-idle.md) 的实际实现。在公开仓库使用同一 main 提交的两平台构建，核对签名清单、安装包与归档，发布后交给游目官网任务 YM-503。保留以往版本与协议，不修改 GitHub 账单。

## Acceptance

- [ ] 实际源码已推送，Linux、Windows 和 macOS 构建与验证均通过。
- [ ] 0.2.0 版本和提交一致，二进制、校验和及更新签名独立验证。
- [ ] 公开 Release 标签指向构建提交，匿名可读，官网取得同版元数据。

## Verification

先运行 harness verify 和 Swift 测试，查看本地变更与嵌入的公钥。以 GitHub Actions 原生安装和启动测试、下载摘要、包内许可与本地签名验证为准。发布前验证草稿，发布后逐项检查公开下载与 latest 清单，最后核对 main 远端。

## Evidence

已有开发预览 0.1.0，main 初始为 f0c1e47。0.2.0 候选分支 4bd0035 上另有本机录屏授权和静止画面修复，纳入本次核验。

本机 macOS arm64 的首轮 verify 因运行中的 YM_Link 占用 UDP 发现端口失败。确认无活动连接，正常退出客户端后复跑通过，已重开应用。Python 50 项、Rust 113 项通过，2 项默认忽略。另跑真实硬件 H.264 编码的合成帧测试 1/1，Swift release 测试 13/13。未采集屏幕。签名端导出的公钥与内置公钥一致。

专项 CR 覆盖 4bd0035 至 34d813e 的本地变化。镜像周期关键帧问题及回归见 [YML-037](YML-037-mirror-idle.md)。录屏授权按钮与实际采集分离，复核拒绝、再次激活、撤权和已授权分支。修正授权后仍提示首次请求的中英文文案。Swift release 再次通过 13 项。旧候选不用于发布。

a906a84 的安装器复核发现 Windows 安装标题、Mac 映像卷标和说明仍标注旧开发预览。先让脚本测试检出两处不符（8 项中 2 项失败），改为取构建版本。保留原 Inno AppId、安装路径、许可和系统签名提示。8/8 通过。仅使用修正后同一提交的制品。

## Next

检查双平台构建、安装包和公开下载。
