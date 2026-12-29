<p align="center">
  <img src="assets/chameleon-logo.png" width="132" height="132" alt="Chameleon logo">
</p>

<h1 align="center">Chameleon</h1>

<p align="center"><strong>One app. As many phones as you need.</strong></p>

<p align="center">Per-app containers for rootless iOS · iOS 15.0–17.3.1, 18.7.1, 26.0–26.0.1 · arm64 · Version 1.9.83</p>

<p align="center">
  <a href="https://chameleon-tweak.vercel.app/repo/debs/com.flipanybag7.chameleon_latest_iphoneos-arm64.deb"><b>Download latest .deb</b></a>
  &nbsp;·&nbsp;
  <a href="#install">Install via Sileo / Zebra</a>
  &nbsp;·&nbsp;
  <a href="https://chameleon-tweak.vercel.app/repo/">Sileo repository page</a>
</p>

<a href="assets/readme/banner.jpg">
  <img src="assets/readme/banner.jpg" alt="Chameleon companion app screens: overview, container settings, device identity, device preset and device information" width="100%">
</a>

## What is Chameleon?

Chameleon gives a single app several complete data sets on a rootless iPhone — separate logins, caches, preferences and keychain namespaces, switched by a root daemon that journals and verifies every move. Create a second container for another account, then choose which one the app starts in. Each container can carry its own app-visible device answers, proxy, location and isolation options.

> **Status:** all features described below are implemented and working in version 1.9.83. Container switching is device-verified on one app and one device. See [Verification status](#verification-status).

## Screenshots

| Overview | Container settings | Device identity |
|:---:|:---:|:---:|
| <a href="assets/app/overview.jpg"><img src="assets/app/overview.jpg" width="230" alt="Overview screen"></a> | <a href="assets/app/container-settings.jpg"><img src="assets/app/container-settings.jpg" width="230" alt="Container settings screen"></a> | <a href="assets/app/device-identity.jpg"><img src="assets/app/device-identity.jpg" width="230" alt="Device identity screen"></a> |
| **Overview**<br><sub>The live container, proxy and location switches, enrolled apps and the four-tab bar.</sub> | **Container settings**<br><sub>Runtime for a container: proxy, location, the device identity it answers with and the runtime hooks state.</sub> | **Device identity**<br><sub>A coherent mock hardware set — serial, IMEI, MEID, Wi-Fi MAC, carrier — answered to the selected app, never the real values.</sub> |

| Device preset | Device information |
|:---:|:---:|
| <a href="assets/app/device-preset.jpg"><img src="assets/app/device-preset.jpg" width="230" alt="Device preset screen"></a> | <a href="assets/app/device-info.jpg"><img src="assets/app/device-info.jpg" width="230" alt="Device information screen"></a> |
| **Device preset**<br><sub>Pick a coherent hardware set; regional and identifier fields are left alone.</sub> | **Device information**<br><sub>Facts read from the device itself and never written to a profile or backup. Serial, UDID and ECID are hidden on this page.</sub> |

*Captured from 1.9.83 on the test device (iPhone 7 / iPhone9,3, iOS 15.8). The values on the Device Identity screen are mock answers given to the application, not the phone's own.*

## Features

### Containers — container switching

A container is one application's whole data container. The root daemon owns the store outside every app home, parks the outgoing data and installs the incoming data one top-level entry at a time: Documents, Library, caches and preferences. When you switch, the daemon stops the app, parks the live set in its own container and installs the one you chose, journaling each top-level move before it happens and verifying it after. The app's container root and the container manager's metadata never move — only the app's own entries do.

- Switching is two-step by design: choose, then launch.
- Verification is structural (journal record, both sides present, manifest and entry-count checks), not a hash of every file.
- If the daemon cannot tell what is real, it stops and marks the app for recovery instead of guessing.
- The published device evidence covers one app on one device; a round trip returned its home byte-identical.

### Identity — per-container device identity & web fingerprint

Each container can answer the device questions an app asks differently: model and marketing name, iOS version, serial number, IMEI/MEID, Wi-Fi MAC (en0), screen size and scale, memory, locale, timezone, carrier and IDFV. With a per-device licence, new containers start with a generated, internally consistent identity; without one, creation mints no aliases and identity stays off. A container with no identity record of its own follows its profile.

Optional per-container web noise makes canvas pixels, audio samples and WebGL `readPixels` deterministic within a container and different between containers, and the in-app user agent's OS token follows the spoofed version.

- Userspace only: the modem, the network, Apple's servers, the real Settings app and processes outside the selected app still see the real values.
- IMEI/MEID are app-visible answers, not equipment-identity changes.
- Web noise is off by default, applies to `WKWebView` (not Safari), leaves WebGL vendor/renderer strings truthful and does not defeat GPU-timing fingerprints. It can affect captchas, payments or integrity checks. It does not hide a jailbreak.

### Logins — keychain & login isolation

With Container protection on for a container, the Security framework's `SecItem*` entry points rewrite the attributes that identify a keychain item, so items written in one container are invisible in another. The base container keeps the app's original un-namespaced items. On iOS 18 the hooks install a few seconds after the app starts, so during those first seconds an app in another container can still read the base container's un-namespaced items; once the hooks are active, a broad query from another container is refused instead of reaching them. (The 1.9.72 attempt to move the base's items was reverted in 1.9.74.)

- Container protection is the keychain gate only: identity, proxy, location, web, push, iCloud and DeviceCheck each have their own switch on the container.
- The namespace follows the container ID, not the app, so two apps sharing one container share it.
- Code that bypasses `SecItem*` is not separated, and system or SpringBoard processes are not touched.

### Network — per-container proxy & location

Each container can carry its own HTTP, HTTPS or SOCKS5 proxy, with optional credentials, applied to the app's default, ephemeral and background `NSURLSession` configurations. Each can also pin its own `CLLocation` coordinates behind an enable switch, with a map picker, place search and manual entry in the companion app. A container's proxy and location replace the profile's; a container that carries neither follows its profile.

- A proxy is not a VPN: code that opens raw sockets or uses another network stack can bypass it.
- Location rewrites `CLLocation` answers inside the selected app only; it is not GPS hardware and does not change system location or other apps.
- When no accuracy is set, reported accuracy falls back to fixed constants (5 m horizontal, 8 m vertical); the coordinate is the feature.

### Boundaries — iCloud, DeviceCheck & push isolation

New containers created with a licence default to presenting iCloud as unavailable — no ubiquity identity token or ubiquity container URL, and CloudKit reports no account — so the app behaves as iCloud-less and its iCloud-backed state stays with that container locally. They also default to DeviceCheck reporting unsupported, so the device's shared DeviceCheck token is not handed to the app. Push registration can be suppressed per container, so no APNs token is requested and two containers cannot be joined by the same token.

- The Apple ID, iCloud Keychain, App Store receipt and server-side iCloud data are device facts and are not changed.
- DeviceCheck's two bits are held by Apple and are not modified.
- Push suppression is opt-in; local notifications and the permission prompt are untouched, and no fake token is issued.
- iCloud/DeviceCheck isolation is on by default for new containers created with a licence; an unlicensed creation leaves the paid isolation options off, and older containers may have them off.

### Launch — the launch chooser

Turn on **Ask which container** for an app and it asks before its UI appears which container to use. The chooser offers each container, **Keep current**, **Add new container…** and **Delete container…**; a different choice hands the switch to the Chameleon app and reopens the app on that container. A container added from the chooser starts empty. With a licence it gets a fresh generated identity; without one it gets no identity or aliases. Proxy and location stay off either way.

- It only appears for an app with at least two containers and when the switch is on; an app already running is not asked.
- The choice needs the companion app installed because only binaries inside its bundle may ask the daemon to mutate.
- It is opt-in and off by default.

### Families — linked family containers

With **Link family apps** on, containers share a number across the managed Google family (Gmail, YouTube, …) and Meta family (Facebook, Messenger, Instagram, Threads, …). Creating Container 2 for Gmail also creates Container 2 for the other managed Google apps, and switching one switches the set. The set-wide switch is sequential through the daemon, so one failure stops the rest and the message names the app.

- Only the Google and Meta families recognised by bundle prefix, and only apps already managed in Chameleon.
- A linked container is not a different Apple ID or iCloud account.
- The apps are switched one after another, not atomically.

### Control room — Settings panel & self-check

The Settings panel is a client of the daemon: it reports connection, version, live and base containers, the state the apps receive, storage and tombstones, and more. Self-check is one tap over the licence, the daemon, state publication to the apps, the profile store, switches in flight, blocked applications and a live container for every enrollment; it shows PASS/FAIL and writes a report to `Downloads/chameleon-self-check.txt`.

- Mutations stay in the companion app: the daemon only admits them from an executable inside the Chameleon application bundle.
- The Settings panel can read, prepare SSH access and run the self-check, but it is not where you switch a container or edit an identity, proxy or location.
- Self-check verifies what the daemon reports and publishes; it cannot confirm that an application actually honoured the state.

## How it works

1. **Install the package.** Add the source in Sileo or Zebra, or download the `.deb` and open it in Sileo or Filza. The package installs the tweak, the root daemon, the companion app and the Settings panel.
2. **Enroll the app, then create containers.** Pick an app and create a container. Enrollment records the base container and moves nothing; a new container starts empty. With a licence it gets its own generated identity and its own iCloud/DeviceCheck options; without one, identity, aliases and the isolation options stay off. Add, rename or delete containers from the companion app or the launch chooser.
3. **Switch.** Choose the container you want. The daemon stops the app, parks the live data, installs the target's data, journals and verifies every move, then commits. If it cannot tell what is real, it stops and marks the app for recovery instead of guessing.
4. **Launch.** Open the app. It reads the daemon's published state, resolves the live container and applies that container's keychain namespace, identity, proxy, location and isolation options. With **Ask which container** on, the chooser comes first.

Nothing moves while the target app is running, because its open file descriptors would keep writing into a directory being moved away. If a switch is interrupted, the launch gate refuses to start the app until the state is inspected or reconciled.

## Install

Chameleon installs as package **`com.flipanybag7.chameleon`** (`iphoneos-arm64`).

### Direct `.deb`

1. Download [`com.flipanybag7.chameleon_latest_iphoneos-arm64.deb`](https://chameleon-tweak.vercel.app/repo/debs/com.flipanybag7.chameleon_latest_iphoneos-arm64.deb) on the device.
2. Open it in Sileo or Filza.
3. Choose Sileo, confirm and install. Sileo resolves the declared dependencies.

The download link is a stable link to the latest staged package. The [repository page](https://chameleon-tweak.vercel.app/repo/) also links the versioned `.deb`, `Packages`, `Release` and the package SHA-256 checksum.

### Sileo / Zebra repository

The live source is **https://chameleon-tweak.vercel.app/repo/**. It is static: `Packages` and `Release` are plain text files served from this repository's `repo/` directory and rebuilt at deploy time by `bash scripts/build.sh`.

- **Sileo:** Sources → `+` → paste `https://chameleon-tweak.vercel.app/repo/` → **Add Source**
- **Zebra:** Sources → `+` → paste `https://chameleon-tweak.vercel.app/repo/` → **Add**

Refresh, find **Chameleon** and install. Future packages appear as updates in the same source. The repository landing page is [chameleon-tweak.vercel.app/repo/](https://chameleon-tweak.vercel.app/repo/).

## Requirements & compatibility

- A **rootless jailbreak** — there is no non-jailbroken or sandboxed mode; the daemon needs to open another app's data container.
- **iOS 15.0–17.3.1, iOS 18.7.1 and iOS 26.0–26.0.1, arm64**, installed under `/var/jb`.
- Dependencies: `ellekit | mobilesubstrate` for injection and `preferenceloader` for the Settings panel.
- **Switching and container management are free.** A **per-device licence** unlocks the identity, fingerprint, proxy and location features; the device code and licence import are in **Settings → License**.
- Published device evidence: **iPhone 7 (iPhone9,3), iOS 15.8, Dopamine rootless**. The other supported versions are not yet in the published device evidence. Rootless palera1n is plausible but untested.

## Verification status

All features described in this README are implemented and working in version 1.9.83. The published device round covers container switching and enrollment on one app, one device and one jailbreak.

### Verified on device

- Container switching and enrollment on one app (`com.facebook.Facebook`) and one device (iPhone9,3, iOS 15.8, Dopamine rootless).
- Enrollment moved nothing: 4,794 of 4,794 entries unchanged.
- A switch parked five entries, each journaled and verified; a round trip returned the app's home byte-identical, with 4,792 of 4,793 entries matching by inode and zero attribute mismatches.
- The launch gate, the recovery/reconcile operation, the daemon's XPC surface and its state publication were exercised in the same round.

That is one app and one device. It is not a safety guarantee, and the project has damaged a container before.

### Not supported or not claimed

- **No jailbreak-detection bypass.** Chameleon does not hide itself or the jailbreak.
- **No hardware serial, IMEI or MEID change.** IMEI/MEID are userspace answers to the app; the modem and network keep the real equipment identity.
- **Not a different phone to Apple.** Apple ID, iCloud account, App Store receipt and DeviceCheck's two bits are device facts.
- **No Crane-container import** or 1.7.x-payload adoption, and no off-device backup restore.
- **Not a full clone of an app.** System processes and state another process owns are outside the layer.

## Safety & backups

No one can honestly promise Chameleon is safe for your app data. The evidence-backed behaviours are narrower: enrollment moves nothing; only a parked or empty payload can be installed; every top-level move is journaled and verified; a failure aborts and restores; and an ambiguous state stops and refuses instead of guessing.

**Back up before you enroll.** Chameleon moves app data. Back up the app's live container folder and anything already parked with Filza before enrolling it. Chameleon cannot restore an off-device backup into a container, and the app's export/import carries profiles and settings, not container payloads.

To get data back, switch back to the original container — its data is parked there as data. A deleted container is renamed into a tombstone that garbage collection will not remove for seven days.

## Licence

Container switching and container management are free: enrolling an app, creating, switching, renaming or deleting containers and using container protection need no licence. The **identity, fingerprint, proxy and location** features — per-container device identity and aliases, web fingerprint noise, per-container proxy and location, and the iCloud, DeviceCheck and push isolation options — need a **per-device licence**: one licence file bound to one device code and checked offline. The device code and licence import are in **Settings → License**.

## Repository contents

This repository holds the public website, companion-app screenshots and the static package source. The application source code is not published here.

- `index.html`, `style.css`, `site.js`, `assets/` — public marketing site (static HTML/CSS with a small local script for the copy buttons and screenshot lightbox; no external requests)
- `repo/` — static Sileo/Zebra source: `Packages`, `Release` and the current `.deb`
- `scripts/build.sh` — rebuilds the package index from a staged `.deb`
- `vercel.json` — static deployment configuration, caching and security headers

## Local preview

```sh
python3 -m http.server 8080
# site:              http://127.0.0.1:8080/
# Sileo/Zebra page:  http://127.0.0.1:8080/repo/
```

On a phone, tap any screenshot in the gallery to open it in the lightbox. The repository URL on the install cards and repo page has a **Copy** button.

---

<p align="center"><sub>© 2026 Chameleon. Not affiliated with Apple, Sileo, Zebra, Dopamine, Google or Meta.</sub></p>
