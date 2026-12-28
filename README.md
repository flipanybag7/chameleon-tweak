# Chameleon

**Per-app containers for rootless iOS — iOS 15–18, arm64.**

Chameleon gives a single app several complete data sets on a rootless iPhone: separate logins, caches, preferences and keychain namespaces, switched by a root daemon that journals and verifies every move. Each container can carry its own app-visible device answers, proxy, location and isolation options.

This repository holds the public Chameleon website, companion-app screenshots and the static Sileo/Zebra package source. The application source code is not published here.

## What's here

- `index.html`, `style.css`, `assets/` — the public marketing site (static HTML/CSS/SVG, no JavaScript)
- `repo/` — static Sileo/Zebra source: `Packages`, `Release` and the current `.deb`
- `scripts/build.sh` — rebuilds the package index from a staged `.deb`
- `vercel.json` — static deployment configuration

## Current package

- **Package:** `com.flipanybag7.chameleon`
- **Version:** `1.9.81`
- **Architecture:** `iphoneos-arm64`
- **Direct download:** [`repo/debs/com.flipanybag7.chameleon_latest_iphoneos-arm64.deb`](repo/debs/com.flipanybag7.chameleon_latest_iphoneos-arm64.deb)

## Install

### Sileo / Zebra repository

1. Deploy this repository as a static site (for example on Vercel with Root Directory `.` and build command `bash scripts/build.sh`).
2. In Sileo or Zebra, add `https://<your-domain>/repo/` as a source.
3. Refresh and install **Chameleon**. Future packages appear as updates in the same source.

### Direct `.deb`

Download the package on the device and open it in Sileo or Filza. Sileo resolves the declared dependencies:

- `ellekit | mobilesubstrate`
- `preferenceloader`

## Requirements

- A rootless jailbreak (there is no sandboxed or non-jailbroken mode)
- iOS 15–18, arm64, installed under `/var/jb`
- Dependencies: `ellekit | mobilesubstrate` and `preferenceloader`
- A per-device licence is required for container changes; read-only status stays open. The device code and licence import are in **Settings → License**

## Status and limits

- Published device evidence covers container switching for one app on one device (iPhone 7, iOS 15.8, Dopamine rootless). Most other features are implemented but not yet in the published device evidence.
- Features are app-visible userspace answers only: the modem, network and Apple still see the real device.
- Back up an app's container with Filza before enrolling it. Chameleon moves app data and cannot restore an off-device backup into a container.
- Chameleon is not a jailbreak-detection bypass, a Crane-container importer or an off-device restore tool.

## Local preview

```sh
python3 -m http.server 8080
# open http://127.0.0.1:8080/
# Sileo/Zebra source page: http://127.0.0.1:8080/repo/
```

## Licence

Chameleon is licensed per device. One licence file is bound to one device code and checked offline. See **Settings → License** in the companion app.

© 2026 Chameleon. Not affiliated with Apple, Sileo, Zebra, Dopamine, Google or Meta.
