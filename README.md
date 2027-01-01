<p align="center"><img src="docs/icon.png" width="128" alt="Payload Tunnel icon"></p>
<h1 align="center">Payload Tunnel</h1>
<p align="center">Opens .ehi and .hat files. For Windows, Mac, Linux and Android.</p>
<p align="center"><img src="docs/off.png" width="250" alt="Payload Tunnel: before connecting"> <img src="docs/on.png" width="250" alt="Payload Tunnel: connected"> <img src="docs/share.png" width="250" alt="Payload Tunnel: sharing with phones"></p>

Someone sent you an `.ehi` file from HTTP Injector or a `.hat` file from HA Tunnel Plus, and you are on a computer. Payload Tunnel opens the file and connects your whole device with it. You can also enter an SSH server with your own payload, proxy or SNI. It is **unofficial** and not connected to the makers of those apps.

It is free and open source, and it has no ads, accounts or analytics.

## What it does

- **Opens files simply.** Double-click a file, or choose it in the window.
- **Keeps the file's secrets.** You see its name, type and the sender's note, never the server's address or password.
- **Connects to your own SSH server** directly, with a payload, or inside TLS with a site name you choose.
- **Covers the whole device.** Every app goes through the connection, not only the browser. If the connection drops, traffic waits instead of leaking out.
- **Tests the connection.** See the ping, the download speed, and whether YouTube, Instagram and Telegram open.
- **Shares with phones.** Other phones can use the connection, including the iPhone that gives your computer its hotspot. Scan a code, or type in a proxy address.
- **Cleans up after itself.** Your network settings are put back when you disconnect or quit, and after a crash.

## Install

| System | Download | Then |
|---|---|---|
| **Windows** 10 or later | [`payload-tunnel-1.2-windows-amd64-setup.exe`](https://github.com/pariagh84/payload-tunnel-mac/releases/download/v1.2/payload-tunnel-1.2-windows-amd64-setup.exe) | Open it. If SmartScreen appears, choose **More info > Run anyway** |
| Windows on ARM | [`payload-tunnel-1.2-windows-arm64-setup.exe`](https://github.com/pariagh84/payload-tunnel-mac/releases/download/v1.2/payload-tunnel-1.2-windows-arm64-setup.exe) | The same |
| **Mac** with Apple silicon, macOS 13 or later | [`Payload-Tunnel-1.2-arm64.dmg`](https://github.com/pariagh84/payload-tunnel-mac/releases/download/v1.2/Payload-Tunnel-1.2-arm64.dmg) | Drag **Payload Tunnel** into **Applications** and open it. Then allow it in **System Settings > Privacy & Security > Open Anyway** |
| **Linux** (Ubuntu 22.04, Debian 12 or later) | [`payload-tunnel_1.2_amd64.deb`](https://github.com/pariagh84/payload-tunnel-mac/releases/download/v1.2/payload-tunnel_1.2_amd64.deb) or [`payload-tunnel_1.2_arm64.deb`](https://github.com/pariagh84/payload-tunnel-mac/releases/download/v1.2/payload-tunnel_1.2_arm64.deb) | `sudo apt install ./payload-tunnel_1.2_amd64.deb` |
| **Android** 8 or later | [`payload-tunnel-1.2-android-arm64.apk`](https://github.com/pariagh84/payload-tunnel-mac/releases/download/v1.2/payload-tunnel-1.2-android-arm64.apk) | Open it and allow your browser to install apps. For old phones with a 32-bit processor there is [`payload-tunnel-1.2-android-arm.apk`](https://github.com/pariagh84/payload-tunnel-mac/releases/download/v1.2/payload-tunnel-1.2-android-arm.apk) |

The warnings appear because the apps are not registered with Microsoft or Apple, which costs money every year. You only see them once. A portable `.zip` for Windows, a `.tar.gz` for other Linux systems and the SHA-256 sums are on the [release page](https://github.com/pariagh84/payload-tunnel-mac/releases/latest).

<p align="center"><img src="docs/windows.png" height="420" alt="Payload Tunnel on Windows"> <img src="docs/android.png" height="420" alt="Payload Tunnel on Android"></p>

## What it can open

| | Supported |
|---|---|
| `.ehi` files from current versions of HTTP Injector (about 6.5 and later), with an SSH or V2Ray server | Yes |
| `.ehi` files from older versions | No, ask the sender to export it again |
| `.hat` files that hold a V2Ray server (VLESS, VMess, Trojan, Shadowsocks) | Yes |
| Other `.hat` files, and ones in the newest format | No |
| Files that have expired, or are locked to a device, network or password | No, the app respects the lock |

> [!NOTE]
> So far it has been tested with files made for testing, not with files exported by the phone apps. If yours does not open, please open an issue with the error message. Do not attach the file, because it gives access to someone's server.

## Before you rely on it

- **Your computer asks for permission.** Covering every app needs administrator rights, so Windows, macOS or Linux asks when you connect.
- **You are trusting whoever made the file.** The owner of a server can see which sites you visit, though not what you do on sites that use HTTPS.
- **What has been tested.** The Windows (x64), Linux and Android versions were tested on GitHub's machines and in an emulator, and the Mac version on a real Mac. Sharing with real phones, Android on a real phone, and Windows on ARM have not been tested yet. If something does not work, please open an issue.

## Build from source

Every push builds the Windows, Linux and Android versions on GitHub, in [`build.yml`](.github/workflows/build.yml). For the Mac version you need [Go](https://go.dev/dl/) and the Xcode command line tools.

```bash
git clone https://github.com/pariagh84/payload-tunnel-mac.git
cd payload-tunnel-mac
bash packaging/cores.sh cores
CORES="$PWD/cores" bash packaging/build.sh Injector
```

The installer is then in `build/`. Run the tests with `cd engine && go test ./...`.

| Folder | What it does |
|---|---|
| `engine` | The networking, in Go. Several apps share it, so it can do more than this app uses |
| `apps/Injector`, `apps/Kit` | The Mac app, in Swift |
| `ui` | The window on other systems |
| `shell`, `android` | The Windows, Linux and Android apps around it |
| `packaging`, `ci` | Draw the icons, make the installers, and test them |

More apps: [Kabootar](https://github.com/pariagh84/kabootar) finds Telegram proxies and covers the whole device, [MahsaNG](https://github.com/pariagh84/mahsang-desktop-mac) finds free servers, and [NPVT Opener](https://github.com/pariagh84/npvt-opener) opens `.npvt` files.

## License and credits

[GPL-3.0](LICENSE). This app builds on the work of others, listed in [NOTICES](packaging/licenses/NOTICES.txt).
