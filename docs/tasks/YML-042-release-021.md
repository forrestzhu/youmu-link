# YML-042：发布 YM_Link 0.2.1 与双平台签名更新

Status: verifying
Workflow: maintenance
Requires-Device: no
Tests: harness verify，Swift 和 Windows UpdateTests，三平台原生 CI，0.2.0 客户端升级验证

## Scope

按用户授权将 YML-040 / YML-041 的连接提示修复作为 0.2.1 稳定版发布到 GitHub，Windows x64 与 macOS arm64 沿用 0.2.0 已信任的更新公钥。保留现有协议与旧版本。

## Acceptance

- [ ] 核实修复的云端 Mac CI，0.2.1 由同一经验证提交构建两个平台的安装包和归档。
- [ ] 两端 0.2.0 更新逻辑可接受对应的签名清单与下载，拒绝重复升级。
- [ ] 发布稳定版，核实最新版本、标签、九项资产及公开更新入口。

## Verification

本地 harness verify、Swift 与 .NET 更新检查，GitHub 原生构建、启动及安装测试。对照构建摘要与包内版本、提交及许可。先检查草稿，发布后匿名核验文件、签名与更新地址。原设备互联 not-applicable（发布维护）。

## Evidence

1158b93 的 Mac 排队任务被文档提交取代。8258bb7 仅改文档，[macOS 原生任务](https://github.com/forrestzhu/youmu-link/actions/runs/51725496579/job/159902343721) 与 Windows、Linux 检查均成功。签名端公钥与 0.2.0 内置公钥一致。

本地 verify 通过，Python 51 项与 Rust 114 项通过，2 项默认忽略。

## Next

完成版本、升级路径和制品核验后发布。
