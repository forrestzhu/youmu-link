# YML-040：macOS 后台间歇弹出操作未完成

Status: done
Workflow: behavior
Requires-Device: no
Tests: desktop::runtime::tests 自动与手动身份冲突、重复事件，macOS ModelsTests

## Scope

排查空闲 macOS 客户端出现「后端未能接受此操作」。覆盖本地连接反馈、错误映射与本机安装验证，不改变协议、身份验证、信任或重试周期。

## Spec

当自动重连或入站探测发现身份不匹配时，拒绝连接并在连接区保留警告，重复探测不应弹窗。手动连接仍提示具体失败原因。后台版本不兼容仍需提示升级。未知错误不得回显原文。

## Acceptance

- [x] 真实回环握手拒绝冲突身份，无新配对或信任。自动探测不反复产生同一事件，手动操作保留反馈。
- [x] Swift 快照和中英文文案区分后台警告与手动失败。
- [x] 完整门禁、macOS 打包及本机启动通过。

## Verification

先运行 cargo test 和 swift test 复现，再跑相关回归、harness verify、build_macos.py 与签名和启动检查。第二设备 not-applicable（验证本地报错路径，不验收真机互联）。

## Evidence

2026-12-25，基于 48d58de，macOS 26.3.1 arm64。截图是 macOS 的未知错误兜底，同一句提示可来自多个路径。历史日志没有对应明细，无法确认原弹窗发生时的设备、地址或具体操作。

- RED：旧版回环握手遇到保存端点的身份冲突，实际返回附带移除配对建议的长消息，原界面仅匹配短消息。每次自动拨号均可产生新错误编号，重试计时器每 5 秒选一个候选。Swift 新回归中后台事件触发弹窗，连接忙、无法连接与启动时共享目录不可用均回退为截图提示。
- GREEN：Rust 统一身份错误，桌面快照增加 error_is_background。自动或入站连接的身份、版本及认证前警告在连接区显示，连续同类警告不重复递增编号。保留取消代际、活动会话、配对窗口和认证后错误处理。手动连接的真实错误仍逐次提示。Swift 保持未知错误脱敏，中英文提示补全。
- cargo 回环覆盖自动、入站和手动冲突，实际拨号和公告端点仍受校验，冲突不进入 Known、不新增信任。断开、取消、重新配对与认证后协议错误回归通过。swift test --package-path macos 15 通过。python3 scripts/harness.py verify 成功（Python 51、Rust 113 通过，默认忽略硬件编码及吞吐基准 2 项，rustfmt 与仓库检查通过）。
- build_macos.py 使用原 Apple Development 身份构建 0.2.0 本机版，目标 macOS 14+。新旧签名指定要求一致，严格验签、移位中英文资源检查通过。确认无已建立的 TCP 会话后退出旧版，释放发现端口完成 verify，原子替换并启动。安装版与候选主程序逐字节一致，窗口、TCP 监听与 UDP 正常，配对和共享配置逐字节未变。备份保留在忽略入库的 artifacts/yml040。
- not-run：原现场长期观察、Quest 真机、Windows 原生、macOS 14 / Intel。窗口检查只证明实际启动。未发 Release。

## Next

若再次出现提示，按具体文案、发生时间与是否有手动操作对照排查，无需预先清除配对。
