# YM_Link

<img src="assets/app-icon/ym-link.svg" width="96" height="96" alt="YM_Link app icon">

**Your computer. Your Quest. One private cinema.**

The Windows and macOS desktop companion for **Youmu VR Player** on Meta Quest 3 and 3S. Bring your computer's videos into your headset over your local network.

[**Download YM_Link**](https://youmu.forrestzhu.com/ym-link/#download) · [Latest release](https://github.com/forrestzhu/youmu-link/releases/latest) · [Setup](docs/engineering/DISTRIBUTION.md) · [简体中文](docs/README.zh-CN.md) · [Youmu VR Player](https://youmu.forrestzhu.com/en/)

[Get Youmu on Meta Quest](https://www.meta.com/experiences/youmu-vr-player/1376678865521014/) · [Engineering blog](https://youmu.forrestzhu.com/en/blog/)

![YM_Link connects Windows or macOS to Youmu on Quest 3 / 3S over an encrypted local network. Pair with four digits, share selected folders, and browse, stream or transfer videos without a cloud relay. Screen mirroring is experimental.](docs/assets/ym-link-overview-v2.png)

## Bring your library with you

Share the folders you choose. Browse computer videos in Youmu, stream them without copying first, or transfer them to your headset for later.

## A bigger screen for your desktop

Mirror a selected display with optional system audio. Screen mirroring is experimental; real capture, Quest playback and audio synchronization are still being validated.

## Pair once. Keep it local.

Find your computer on the same network, enter a four-digit pairing code and reconnect with saved trust. Connections are encrypted; YM_Link needs no account or cloud relay.

## Get started

1. Install YM_Link on your computer and open a compatible Youmu build with **YM_Link protocol v4** on your Quest 3 or 3S. Compatibility with the current Meta Store build has not been verified.
2. Connect both devices to the same local network, open **YM_Link** in Youmu and pair with the four-digit code.
3. Add a shared folder on your computer, then browse it in your headset.

**Compatibility.** Current desktop builds target Windows x64 and Apple Silicon Macs (macOS 14+). Builds are unsigned / not notarized. Intel Mac, Windows ARM64 and older target OS versions have not been validated. Use the [download guide](docs/engineering/DISTRIBUTION.md) for current builds and installation notes. See [validation status](docs/STATUS.md) for tested behavior; Quest video playback also needs further hardware validation. Youmu's access requirements apply to external media sources.

---

[Report a bug](https://github.com/forrestzhu/youmu-link/issues) · [Development guide](docs/engineering/DEVELOPMENT.md) · [Documentation](docs/README.md) · [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md)

Original code: [Apache-2.0](LICENSE). [Third-party notices](THIRD_PARTY_NOTICES.md).

Starting with 0.2.0, YM_Link checks GitHub for signed updates by default. Turn this off in the app or cancel a pending update before quitting. The published 0.1.0 preview requires a manual upgrade. See [update details](docs/engineering/DISTRIBUTION.md#desktop-update-channel-020).
