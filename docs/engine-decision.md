# VPN engine decision — open

Do not lock the app to a core until Android and iOS proof-of-concepts are tested against the actual AEXVA protocol set.

## Candidate findings (initial research)

- sing-box has mature Android/Apple platform integration and documents VLESS, Hysteria2, and NaiveProxy outbounds. Its current official outbound reference does not list Mieru, so it cannot be assumed to cover the full AEXVA protocol set by itself.
- The official Mieru project documents its standalone client for Windows, macOS, and Linux. For mobile it lists third-party clients (Android: ClashMetaForAndroid, Karing, ClashMi and others; iOS: Karing, ClashMi, Shadowrocket). This proves protocol availability in existing mobile apps, not that the standalone Mieru client can be embedded unchanged.
- The current AEXVA backend emits Mihomo-native Mieru entries. Mihomo is therefore a candidate for Android, but upstream iOS embedding must be proven rather than assumed.
- The `enfein/mbox` fork of sing-box explicitly implements a Mieru outbound and provides Android release binaries. Its maintainers call it a reference implementation, warn that not all sing-box features are guaranteed, and recommend maintaining a fork. iOS/Packet Tunnel embedding still needs a build and device proof.
- Upstream sing-box documents VLESS, Hysteria2, and NaiveProxy; Mieru is an addition in the mbox fork, not upstream sing-box.
- Both Mieru and mbox are GPL-3.0 projects. Before embedding or distributing them inside AEXVA Client, review source-distribution, relinking, signing, and App Store obligations. Do not assume the client can remain closed-source.

## Required proof-of-concept matrix

| Capability | Android | iOS |
|---|---|---|
| VLESS / REALITY | prove | prove |
| Hysteria2 | prove | prove |
| NaiveProxy | prove | prove |
| Mieru | prove | prove |
| System VPN lifecycle | prove | prove |
| reconnect after network change | prove | prove |
| traffic counters | prove | prove |

## Decision rule

Prefer one core on both platforms only if it supports all required protocols and can be legally and reliably embedded in both app targets. Otherwise use a common Flutter UI with platform-specific engine adapters, while keeping the subscription/domain contract identical.

Before shipping, review upstream licenses and redistribution obligations for every embedded core and native dependency.

## Leading candidate

`enfein/mbox` is the first engine candidate to test because it combines the sing-box protocol ecosystem with a documented Mieru outbound. It is not selected yet: verify the exact AEXVA configuration fields (VLESS/REALITY, Hysteria2, NaiveProxy, Mieru), Android AAR integration, iOS XCFramework/Packet Tunnel build, lifecycle behavior, performance, and license obligations before committing to it.
