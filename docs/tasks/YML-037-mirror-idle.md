# YML-037：macOS 静止桌面镜像可持续解码与中途加入

Status: verifying
Workflow: behavior
Requires-Device: yes
Tests: desktop::capture::platform::tests，Mac 硬编码合成帧测试

## Scope

关联游目 YM-491。Mac 已显示共享中但 Quest 3S 等待首帧、随后停在 1542 ms 缓冲。本轮仅变更 macOS 采集至 H.264 编码段，不更改协议、授权、配对或 Windows。

## Spec

桌面静止时保持低频画面供接收端解码，中途打开可在约一秒内拿到新的独立帧。时间戳单调。空白、挂起、停止和失败不得重发缓存。

## Acceptance

- [x] 静态图片仍有后续时间戳及周期关键帧。
- [ ] 真实用户设备待验。

## Verification

合成像素缓冲由 VideoToolbox 编码，检查单调时间戳、第二个 IDR、空白后停止输出。运行 harness verify，不主动采集用户屏幕。

## Evidence

ScreenCaptureKit 11.1.1。旧回调仅在获得图像时编码，关键帧间隔按帧数。Apple [SCFrameStatus](https://developer.apple.com/documentation/screencapturekit/scframestatus/complete) 说明桌面不变时可能没有新帧。未取得故障发生时的包时间线。

2026-12-15，基于 4bd0035 工作树。静止期间保留最后一个 GPU 像素缓冲，约每 100 ms 提交一次，按单调时钟每秒申请关键帧。空白、暂停更新或无效图像清空缓存，停止时回收工作线程。没有协议变化。

- Mac 本机 VideoToolbox 测试通过。无录屏的合成 BGRA 64 × 64 像素缓冲，输出时间戳为 0、100000、1100000、1100001 微秒，第三帧为独立关键帧，清空后不再编码。首次 verify 因本机进程占用 UDP 发现端口失败，确认没有活动连接后正常终止并重新独立运行。verify 通过，Cargo 113 项通过，两个默认忽略的用例中硬编码已单独验证，吞吐基准本轮未跑。
- build_macos.py 生成 0.2.0 本地版。对比原版与候选 Apple Development 指定要求一致，严格验签、资源自检通过，原子换入后重启，监听正常。备份与验证日志在 artifacts/yml037。未请求录屏、未发版、未更新 Windows。

## Next

Quest 3S 佩戴时检查中途加入、静止、恢复和停止，不能用硬编码单测推断屏幕内容。
