# Desktop downloads and packaging

YM_Link currently targets **Windows x64** and **macOS on Apple Silicon**. The build target is Windows 10 1903+ / macOS 14+; the systems actually tested, and outstanding device acceptance, are recorded in [STATUS](../STATUS.md). Intel Macs and Windows ARM64 do not have a package in this pipeline.

## Downloads

[YM_Link 0.2.1](https://github.com/forrestzhu/youmu-link/releases/tag/v0.2.1) includes installers, ZIP archives, SHA-256 checksums and a signed update manifest. [Build and publication record](../tasks/archive/YML-042-release-021.md).

Installed Windows x64 and Apple silicon Mac apps running 0.2.0 can update automatically. Choose **Check & update** to start now. Once the update is ready, quit the app and reopen it. On Windows, choose **Exit** from the tray menu.

For the 0.1.0 preview or portable Windows copies, use the [latest release](https://github.com/forrestzhu/youmu-link/releases/latest) to update manually. Choose the EXE for Windows x64 or the DMG for an Apple silicon Mac.

### Previous preview

The manually published [development preview v0.1.0-preview.20261030.1](https://github.com/forrestzhu/youmu-link/releases/tag/v0.1.0-preview.20261030.1) provides Windows x64 EXE / ZIP and macOS arm64 DMG / ZIP downloads without a GitHub login, with a `.sha256` file beside each download. These are the exact tested CI outputs from source `62cf58ca4b0f79da7098b90fdb23c7760f3cbc55`.

A compatible Youmu headset build must include YM_Link application protocol v4 and four-digit pairing. Compatibility with the currently published Meta Store build has not been verified.

Releases are published manually after verification. Successful main builds do not automatically create or update a public Release.

## CI outputs

[Repository checks](../../.github/workflows/repository-checks.yml) run on pushes to `main`, pull requests, and manual dispatch. Linux runs the repository and Rust gates. Each native runner builds the application, collects exact dependency licenses, and creates:

| Platform | Installer | Portable / archive copy |
| --- | --- | --- |
| Windows x64 | `YM_Link-{version}-windows-x64-{sha12}-setup.exe` | `YM_Link-{version}-windows-x64-{sha12}.zip` |
| macOS arm64 | `YM_Link-{version}-macos-arm64-{sha12}.dmg` | `YM_Link-{version}-macos-arm64-{sha12}.zip` |

Every file has a sibling `.sha256` checksum. `BUILD-INFO.json` records the full source revision and platform. All packages include the project license, notice, and collected third-party license texts. The DMG also embeds them in the app's `Contents/Resources/legal`, so they remain available after installation.

Windows uses the Inno Setup 6 compiler supplied by the runner and installs to the current user's Local Application Data under `Programs/Youmu/YM_Link`. It adds a Start menu shortcut and an entry in Installed Apps; it does not request elevation. A selected-by-default installation task creates a desktop shortcut, and the completed wizard offers a selected-by-default option to open YM_Link. Both can be unchecked; subsequent installations retain the previous desktop-task selection. Silent installations never open the application automatically. Uninstallation removes the installed files and shortcuts and preserves application settings and pairing state. The pipeline tests both default and deselected desktop-task installations in a temporary directory, compares every installed payload byte, checks shortcut targets and silent no-launch, runs the app's bounded native backend smoke test, then verifies uninstall cleanup. The smoke test refuses to overwrite a pre-existing preview installation or shortcuts. Interactive completed-page behavior still needs manual acceptance.

The macOS DMG is a compressed, read-only disk image with an Applications shortcut. Drag `YM_Link.app` into Applications, then eject the image. Packaging verifies the image, mounts it read-only, checks its app payload and legal metadata, and verifies the signature. CI also copies the app out of the mounted image and checks localized resources in the relocated app before detaching it.

**Platform signatures.** The Windows EXE is not Authenticode signed. The macOS app is ad-hoc signed, and neither the app nor DMG is notarized. Windows SmartScreen or macOS Gatekeeper may warn or block launch; producing an installer does not establish signing, notarization, OS compatibility, or real Quest playback acceptance.

## Availability

Successful main push / manual main runs upload their artifacts for **7 days**. Download them from a successful run under [Actions](https://github.com/forrestzhu/youmu-link/actions/workflows/repository-checks.yml). GitHub Actions artifact downloads require signing in to GitHub. Pull requests verify packages but do not upload them.

The workflow has read-only repository permissions and does **not** create tags, GitHub Releases, or public download assets. Publishing a release is a separate manual maintainer action; the first preview above was explicitly authorized on 2026-10-30. The website links only to assets whose publication and anonymous download access have been verified.

## Build locally

Build the native application first; see [development setup](DEVELOPMENT.md). Then collect the licenses and package on the same OS:

```powershell
# Windows: Inno Setup 6 is required, in addition to the normal build dependencies.
python scripts/collect_licenses.py --output dist/legal --windows-assets windows/YM_Link/obj/project.assets.json
python scripts/package_installers.py --platform windows-x64
# Pass --iscc C:\path\to\ISCC.exe if the compiler is outside its standard location.
```

```bash
# macOS: uses the system codesign and hdiutil tools.
python3 scripts/collect_licenses.py --output dist/legal
python3 scripts/package_installers.py --platform macos-arm64 --smoke-test
```

Outputs are ignored under `dist/packages/`. `--revision` accepts a full 40-character source SHA and defaults to HEAD. Both installers consume exactly the ZIP payload admitted by the existing file, license, symlink / reparse-point, and build-path privacy checks. ZIP packaging remains independently available through `scripts/package_build.py`.

Use Windows `--smoke-test` on a disposable test account or CI runner: it installs, starts, and uninstalls the application and therefore writes the test account's normal settings / identity state. It refuses an existing installation, but it is not a state isolation mechanism.

## Tool references

- [GitHub Windows 2025 runner inventory](https://github.com/actions/runner-images/blob/main/images/windows/Windows2025-Readme.md)
- [Inno Setup non-administrative installation](https://jrsoftware.org/ishelp/topic_setup_privilegesrequired.htm)
- [Inno Setup installer options](https://jrsoftware.org/ishelp/topic_setupcmdline.htm) and [uninstaller options](https://jrsoftware.org/ishelp/topic_uninstcmdline.htm)
- [Apple disk image formats](https://support.apple.com/guide/disk-utility/dskutl11888/mac)

## Desktop update channel (0.2.0)

The first upgrade from 0.1.0 requires a manual install. Starting with 0.2.0, YM_Link checks GitHub for stable versions by default. Users can disable checks, trigger a check and update, or cancel a staged update. The check uses a fixed release URL. GitHub receives normal request metadata including IP address. No video, directory, identity or pairing data is sent. Offline use remains available.

The apps download a signed manifest from the [latest release](https://docs.github.com/en/rest/releases/releases#get-the-latest-release) at `releases/latest/download/ym-link-update.json`. Only a strictly newer stable x.y.z is eligible. Each client derives its own fixed asset URL from the tag vX.Y.Z and revision. The envelope contains base64 payload bytes and a DER P-256 signature over those bytes using SHA-256. The trusted public key ships in both applications. The clients check the exact size and SHA-256 of the selected package before installation. This signature is independent of Windows Authenticode and Apple notarization. The 0.2.0 and 0.2.1 packages lack both.

- Windows x64 requires a matching per-user installation. On exit it launches the verified [Inno installer](https://jrsoftware.org/ishelp/topic_setupcmdline.htm) without requesting a restart. Closing to the tray leaves the app running. Portable users receive a download link.
- macOS arm64 uses the sealed app inside the ZIP. On exit the updater verifies the bundle and swaps it into the writable original location. Move the app off the DMG first. A failed check leaves the original in place. A new signing identity may require reauthorizing screen recording.
- An interrupted download is retried on a later check. For manual recovery, install a verified package over the same location. Pairing and shares live outside the install directory.

### Preparing a future release

After review, collect both tested packages from the same revision with their original names in a clean directory. Verify the artifacts against trusted build checksums and metadata. Keep the private P-256 key outside the repository and CI, with a separate protected backup. Run on the signing machine:

```sh
python3 scripts/sign_update.py <package-directory> --revision <40-hex-commit> --key <private-key-path>
```

The tool checks the key against the embedded public key and creates a new file without uploading anything. A separately authorized stable release needs the exact signed packages and manifest together. Previews have no automatic delivery. Losing this key requires a manual client upgrade to establish a new trust anchor.

### Encrypted file benchmark

Run `python3 scripts/benchmark_link.py --output artifacts/link-performance.json` in a checkout containing the preview commit. Run on each native host with the same power policy and an idle machine. The report contains per-trial measurements, source digests and medians for both versions. Three trials each read a synthetic 16 MiB file and verify all bytes over encrypted loopback. Requests start at depth two, ramp up to four or sixteen, then perform 25 isolated 16 KiB reads. First-block sizes differ by version. This measures host file serving and response decoding. Wi-Fi throughput, video decode and display timing require separate headset runs.
