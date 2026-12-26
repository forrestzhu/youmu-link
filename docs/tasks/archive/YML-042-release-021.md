# YML-042：发布 YM_Link 0.2.1 与双平台签名更新

Status: done
Workflow: maintenance
Requires-Device: no
Tests: harness verify，Swift 和 Windows UpdateTests，三平台原生 CI，0.2.0 客户端升级验证

## Scope

按用户授权将 YML-040 / YML-041 的连接提示修复作为 0.2.1 稳定版发布到 GitHub，Windows x64 与 macOS arm64 沿用 0.2.0 已信任的更新公钥。保留现有协议与旧版本。

## Acceptance

- [x] 核实修复的云端 Mac CI，0.2.1 由同一经验证提交构建两个平台的安装包和归档。
- [x] 两端 0.2.0 更新逻辑可接受对应的签名清单与下载，拒绝重复升级。
- [x] 发布稳定版，核实最新版本、标签、九项资产及公开更新入口。

## Verification

本地 harness verify、Swift 与 .NET 更新检查，GitHub 原生构建、启动及安装测试。对照构建摘要与包内版本、提交及许可。先检查草稿，发布后匿名核验文件、签名与更新地址。原设备互联 not-applicable（发布维护）。

## Evidence

1158b93 的 Mac 排队任务被文档提交取代。8258bb7 仅改文档，[macOS 原生任务](https://github.com/forrestzhu/youmu-link/actions/runs/51725496579/job/159902343721) 与 Windows、Linux 检查均成功。签名端公钥与 0.2.0 内置公钥一致。

本地 verify 通过，Python 51 项与 Rust 114 项通过，2 项默认忽略。

### 发布与更新回验

- [v0.2.1](https://github.com/forrestzhu/youmu-link/releases/tag/v0.2.1) 于 2026-12-26 00:53:34 UTC 公开为 Latest，Release ID 497888004。标签、两个平台的 BUILD-INFO 及签名清单均指向 `752a48b228981516a8f5c333cbc40659271132f9`。
- [三平台 CI](https://github.com/forrestzhu/youmu-link/actions/runs/51872262979) 与[密钥扫描](https://github.com/forrestzhu/youmu-link/actions/runs/51872262954) 均通过。Mac 端 Swift 15 项、Rust 114 项通过，Windows Rust 124 项及 WPF 原生应用、启动和 Inno 覆盖安装检查通过。按 CI 默认分别忽略 2 和 3 项。加密读取基准均执行成功。
- 从构建提取原件，核对归档 SHA-256、两端应用版本、更新公钥、许可和四份校验文件。发布前检查草稿 9 项资产，发布后匿名逐个完整下载，大小与 SHA-256 全部一致。公开标签和 latest 均正确，使用内置公钥验签通过。
- 在 macOS 26.3.1 arm64 上分别使用 v0.2.0 的 Swift 更新实现与 .NET LinkRelease 代码，通过真实 latest 地址获取签名清单并按客户端规则下载、核对更新文件。Swift 将解压的公开 0.2.0 副本原子替换为 0.2.1，严格验签与双语资源自检成功，升级结果与只读挂载 DMG 内应用逐文件相同。.NET 下载并校验实际 Windows 安装程序。两端均拒绝同版本和已跳过版本。
- Windows 用户电脑上的 0.2.0 自动退出升级、长期定时检查、Quest 真机互联 not-run。未替换本机安装目录，未改动独立官网部署。Windows 未签 Authenticode，Mac 使用临时签名且未公证。

| 制品 | 字节 | SHA-256 |
| --- | ---: | --- |
| windows-x64 installer | 52129560 | `0ff6aca110b02325622149356148e913fd4284dd453b91286d4475b24282af8e` |
| windows-x64 archive | 72125900 | `8383d2ae04d9ce7878442fbbb4283bd51f4f81250b5ee9d7f28a7fd0060ff8c4` |
| macos-arm64 installer | 4182401 | `158e163d5099315b117ceb7b649df0b4b27a73c530d0ad7f67cb55b9b81c1376` |
| macos-arm64 archive | 3431042 | `9b86c358b872b2c25be6fc59c198bd6aa0a28fff72bc186461325251e338b734` |
| ym-link-update.json | 517 | `99782b026649fd84cd3f4c5cf42ef36cf44c26c54c8eb7f889bdd1d58684fb21` |

## Next

保留 0.2.0 升级基线。Windows 便携版与 0.1.0 用户仍需手动安装。
