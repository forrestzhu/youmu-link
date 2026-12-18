# YML-039：中英文 README 增加游目商店与技术手记入口

Status: done
Workflow: maintenance
Requires-Device: no
Tests: not-applicable (仅更新 Markdown 导航，不涉及应用行为)

## Scope

在中英文 README 的已有导航下增加游目商店和对应语言的技术手记入口。保留下载、安装、语言切换及官网入口。

## Acceptance

- [x] 商店链接指向 Youmu VR Player，技术手记按语言打开。
- [x] 原有内容、应用和发行配置不变。

## Verification

检查两份 README 差异，回读三个 HTTPS 地址及页面内容，运行仓库 check。Rust 和设备测试不适用于文档改动。

## Evidence

对 05a1c69a 上的工作树自查 CR。逐份去掉新增导航后与原文完全一致。商店响应 200，正文含 Youmu，应用编号 1376678865521014 与官网一致。两份博客首页均返回 200，标题分别为 Youmu Engineering 和游目技术手记，均链接同一商店应用。无须修复。仓库 check 通过。

## Next

保持双语链接同步。
