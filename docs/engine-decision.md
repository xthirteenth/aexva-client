# VPN engine decision — mbox integration

The project has accepted GPL-3.0-or-later distribution for the mobile client. `mbox` is selected for the first native integration proof-of-concept. This is an implementation direction, not a claim that mobile VPN traffic is already working.

## Required AEXVA protocols

- VLESS / REALITY
- Hysteria2
- NaiveProxy
- Mieru

The client must use the existing AEXVA server-side configuration and entitlement mechanisms. Do not rewrite the current node agent, Mieru integration, NaiveProxy implementation, or command mechanism to fit a mobile engine.

## Selected engine: `enfein/mbox`

Source: https://github.com/enfein/mbox

Pinned as a Git submodule at `third_party/mbox`, revision `4a94ac692ebd54899b768ba744418851fb164092` on branch `mieru`.

The repository exposes the `experimental/libbox` Go mobile-binding package and `cmd/internal/build_libbox` build target. Its build process can produce an Android AAR and Apple XCFramework from source. The mobile bridge still needs to be connected to the AEXVA app and verified against this exact revision.

Upstream describes Mieru support as a reference implementation, does not guarantee every sing-box feature, and recommends maintaining a fork. A known limitation is that UDP outbound cannot use a domain name as the server address. The protocol matrix therefore remains a test requirement, not an assumption.

## Native integration approach

Use a maintained Flutter Android `VpnService` / iOS Packet Tunnel bridge only after verifying that its `libbox` API matches the pinned Mieru fork. The candidate `QUSAD-prod/sing_box` Flutter package exposes the required Android and iOS lifecycle and accepts locally built native core artifacts, but compatibility with the pinned `mbox` build must be established before it is added as a dependency.

Build outputs must be generated from the pinned source; do not commit opaque AAR or XCFramework binaries as substitutes for corresponding source and build instructions. The build pipeline must record checksums and toolchain versions.

## AEXVA profile boundary

The subscription currently exposes an opaque `engine_profile_id`, not protocol credentials or a complete native JSON configuration. The client must resolve that ID through an authenticated AEXVA profile endpoint, then translate the returned profile into the engine configuration. Do not place raw credentials in UI models, logs, analytics, or crash reports. The subscription bearer URL remains in secure storage and must never be logged.

The AEXVA backend remains a separate service. This client licensing decision does not by itself relicense the backend, billing, panel, database, or node-management services.

## Proof-of-concept matrix

| Capability | Android | iOS |
|---|---|---|
| VLESS / REALITY | prove | prove |
| Hysteria2 | prove | prove |
| NaiveProxy | prove | prove |
| Mieru | prove | prove |
| System VPN lifecycle | prove | prove |
| reconnect after network change | prove | prove |
| DNS behavior and leak checks | prove | prove |
| traffic counters | prove | prove |
| app background / process recovery | prove | prove |
| credential redaction in logs | prove | prove |

A proof is not complete merely because a parser accepts a profile. It must establish a tunnel on a physical device, route traffic, confirm DNS behavior, test reconnect, and observe counters against a non-production AEXVA node.

## Build environment and release gate

The current DEV server has no Flutter SDK, Android SDK/JDK, or Xcode. Android native build validation needs a suitable Linux build environment; iOS framework and app validation require macOS/Xcode. No connected state or enabled Connect button is allowed until device-level tunnel tests pass.

Before distributing builds, provide the complete corresponding source, pinned submodule revisions, build scripts/toolchain inputs, GPL text, and third-party notices. Preserve the upstream `mbox` license notice, including its naming/association condition; AEXVA must not use the upstream project name as its own product name or imply endorsement.
