# YML-041：Windows 后台连接警告与手动错误分离

Status: done
Workflow: behavior
Requires-Device: no
Tests: desktop::runtime::tests::identity_conflict_rejects_probes_and_preserves_manual_feedback，Windows 模型、文案和编译后主窗口测试

## Scope

检查 [YML-040](YML-040-macos-background-alert.md) 相关 Windows 反馈。处理自动连接警告分流、共用快照和两端手动恢复指引，不改变配对、协议或发布版本。

## Spec

WPF 将后台事件放在未连接时的连接区，保留已显示的操作失败，连续轮询不打扰用户。手动错误保留逐次反馈，身份冲突等已知消息提供中英文恢复建议，未知信息脱敏。

## Acceptance

- [x] 复现原生模型误分类与文案回退，覆盖手动反馈、后台重试、恢复和兼容性。
- [x] 完成至少两轮独立 subagent CR，修复并复核属实发现。
- [x] 完整门禁、Windows 原生编译、实际 WPF 窗口启动及测试通过。

## Verification

本机 .NET 模型测试先红后绿，交叉编译 WPF。harness verify 后提交推送，Windows CI 执行 build_windows.py --smoke-test、编译后窗口和安装包检查。真机互操作 not-applicable（仅验证本地反馈）。

## Evidence

2026-12-25，基线 1438f8e。Windows 使用主窗内可关闭错误栏。旧模型未读取 error_is_background，会用后台错误覆盖已显示的手动反馈。旧版 .NET 测试片段在 macOS arm64 的 .NET 8.0.402 上直接编译生产 Models.cs、Localizer.cs 和双语资源，复现警告进入错误栏，以及长身份消息、连接忙、无法连接、共享目录离线四项双语回退。修复后相同模型检查通过。WPF Release 项目与测试项目交叉编译通过，0 警告 0 错误，不代表 Windows 启动验证。

- 第 1 轮独立 subagent CR，1438f8e 加 Windows 工作树差异 SHA-256 前缀 53dbd3199ae6。确认 1 项 P2。两次写入间没有轮询时，手动失败与后台警告共享一个错误槽，后写入者覆盖前者。新增 Rust 用例首次失败，原应为目录重复的错误被设备身份警告替换。
- Rust 本地快照拆分 connection_warning 与 error / error_id，连接成功、手动重连或移除配对清除警告，保留操作事件供游标逐次读取。两端兼容上一版后台标记。两种写入次序的 Rust 回归通过，WPF 编译窗口测试覆盖同时展示、警告变化和手动关闭，Swift 覆盖旧快照与同时到达。无网络协议或认证变化。
- 第 2 轮由另一独立 subagent 审查 1438f8e 加 desktop、macos、windows 差异 SHA-256 前缀 3fd73ff3a106。复核第 1 轮覆盖问题关闭，未发现新增问题。
- macOS 26.3.1 arm64，harness verify 通过，Python 51、Rust 114 通过，硬件编码与吞吐基准默认忽略。Swift 15 项与本地 build_macos.py 通过，目标 14+。原开发签名备份换入、启动、主窗口和监听正常，配对和共享配置未变。macOS 14 / Intel 与头显互操作 not-run。

- [1158b93 的 Windows CI](https://github.com/forrestzhu/youmu-link/actions/runs/51724300385/job/159898391553) 成功。windows-2025 上 Rust 124 通过、3 默认忽略。build_windows.py --smoke-test 通过，含 .NET 原生模型 / 中英文文案、编译后 WPF 主窗（合成快照验证警告与前台失败，独立启动窗口）、DLL 生命周期、Release 构建、真实后端启动和清理。安装器、便携 ZIP、加密读取基准和 x64 构建包上传均成功。Linux 检查和 gitleaks 成功，记录时云端 macOS 仍排队，未计作通过。

## Next

Windows 使用 CI 开发制品，未发布 Release，未更改用户的 Windows 安装。
