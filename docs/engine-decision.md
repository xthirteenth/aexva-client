# VPN engine decision — open

Do not lock the app to a core until Android and iOS proof-of-concepts are tested against the actual AEXVA protocol set.

## Candidate findings (initial research)

- sing-box has mature Android/Apple platform integration and documents VLESS, Hysteria2, and NaiveProxy outbounds. Its current official outbound reference does not list Mieru, so it cannot be assumed to cover the full AEXVA protocol set by itself.
- The official Mieru project documents its standalone client for Windows, macOS, and Linux. For mobile it lists third-party clients (Android: ClashMetaForAndroid, Karing, ClashMi and others; iOS: Karing, ClashMi, Shadowrocket). This proves protocol availability in existing mobile apps, not that the standalone Mieru client can be embedded unchanged.
- The current AEXVA backend emits Mihomo-native Mieru entries. Mihomo is therefore a candidate for Android, but upstream iOS embedding must be proven rather than assumed.
- sing-box documents VLESS, Hysteria2, and NaiveProxy, but its current official outbound list does not include Mieru. A fork or separate Mieru adapter may be required.
- The Mieru Go project exposes client APIs for third-party integrations, but mobile builds, VPN/TUN integration, and GPL-3.0 redistribution implications need a proof-of-concept and license review.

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
