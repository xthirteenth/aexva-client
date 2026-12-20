# VPN engine decision — open

Do not lock the app to a core until Android and iOS proof-of-concepts are tested against the actual AEXVA protocol set.

## Candidate findings (initial research)

- sing-box has mature Android/Apple platform integration and documents VLESS, Hysteria2, and NaiveProxy outbounds. Its current official outbound reference does not list Mieru, so it cannot be assumed to cover the full AEXVA protocol set by itself.
- Mihomo supports the Mieru proxy format used by the current backend integration, but upstream iOS support is not established. Do not assume the desktop/Android core can simply be embedded in an iOS Packet Tunnel extension.
- The current AEXVA server-side Mieru implementation uses the Mita engine. A mobile Mieru client path must be independently validated; server support does not imply client-core support.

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
