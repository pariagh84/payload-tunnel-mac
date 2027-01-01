<p align="center"><img src="docs/icon.png" width="128" alt="Payload Tunnel icon"></p>
<h1 align="center">Payload Tunnel for Mac</h1>
<p align="center"><img src="docs/off.png" width="250" alt="Payload Tunnel: the window before connecting"> <img src="docs/on.png" width="250" alt="Payload Tunnel: connected"> <img src="docs/share.png" width="250" alt="Payload Tunnel: sharing with iPhones"></p>

Someone sent you an `.ehi` file from HTTP Injector or a `.hat` file from HA Tunnel Plus, and you are on a Mac. Payload Tunnel opens the file and connects your whole Mac with it. You can also enter an SSH server with your own payload, proxy or SNI. It is **unofficial** and not connected to the makers of those apps.

It is free and open source, and it has no ads, accounts or analytics.

## What it does

- **Opens files the Mac way.** Double-click a file, or drop it on the window.
- **Keeps the file's secrets.** You see its name, type and the sender's note, never the server's address or password.
- **Connects to your own SSH server** directly, with a payload, or inside TLS with a site name you choose.
- **Covers the whole Mac.** Every app goes through the connection, including games and Terminal. If the connection drops, traffic waits instead of leaking out.
- **Shares with iPhones.** Other phones can use the connection, including the iPhone that gives this Mac its hotspot. Scan a code, or type in a proxy address.
- **Cleans up after itself.** Your network settings are put back when you disconnect or quit, and after a crash.

## Install

You need a Mac with Apple silicon (M1 or later) and macOS 13 or later.

1. Download the `.dmg` file from the [latest release](https://github.com/pariagh84/payload-tunnel-mac/releases/latest).
2. Open it and drag **Payload Tunnel** into **Applications**.
3. Open the app. macOS will block it the first time, because it is not notarized by Apple.
4. Go to **System Settings > Privacy & Security**, scroll down, and click **Open Anyway**. You only do this once.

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

- **macOS asks for your password.** Covering every app needs administrator rights, so macOS asks once each time you open the app. To do without it, turn off **Whole Mac**. Then only browsers and other apps that follow the Mac's proxy settings are covered.
- **You are trusting whoever made the file.** The owner of a server can see which sites you visit, though not what you do on sites that use HTTPS.
- **Sharing is tested between programs on a Mac, not yet with real iPhones.** If a phone does not connect, please open an issue.

## Build from source

You need [Go](https://go.dev/dl/) and the Xcode command line tools.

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
| `apps/Injector` | This app's window, in SwiftUI |
| `apps/Kit` | The parts of the window that the apps share |
| `packaging` | Draws the icon and makes the installer |

More Mac apps: [MahsaNG](https://github.com/pariagh84/mahsang-desktop-mac) finds free servers, and [NPVT Opener](https://github.com/pariagh84/npvt-opener) opens `.npvt` files.

## License and credits

[GPL-3.0](LICENSE). This app builds on the work of others, listed in [NOTICES](packaging/licenses/NOTICES.txt).
